require "http/client"
require "uri"

module Vapid
  # HTTP client for sending VAPID-authenticated push notifications.
  #
  # ## Usage
  #
  # ```
  # client = Vapid::Client.new
  # key_pair = Vapid::KeyPair.generate
  #
  # response = client.send_notification(
  #   endpoint: "https://fcm.googleapis.com/fcm/send/...",
  #   audience: "https://fcm.googleapis.com",
  #   subject: "mailto:admin@example.com",
  #   private_key: key_pair,
  #   payload: {"title" => "Hello"}.to_json,
  #   ttl: 3600
  # )
  # ```
  class Client
    # Default TTL (Time To Live) in seconds
    DEFAULT_TTL = 2419200 # 28 days

    # Default urgency level
    DEFAULT_URGENCY = "normal"

    # Valid urgency levels per Web Push protocol
    VALID_URGENCIES = %w[very-low low normal high]

    # Creates a new VAPID client
    #
    # ## Parameters
    # - `timeout`: HTTP request timeout (default: 30 seconds)
    def initialize(
      timeout : Time::Span = 30.seconds
    )
      @timeout = timeout
    end

    # Sends a push notification with VAPID authentication
    #
    # ## Parameters
    # - `endpoint`: The push service endpoint URL
    # - `audience`: The origin of the push service (extracted from endpoint if not provided)
    # - `subject`: Contact information (mailto: or https: URL)
    # - `private_key`: KeyPair for VAPID authentication
    # - `payload`: The notification payload (JSON string or nil for trigger notification)
    # - `user_public_key`: The subscriber's p256dh key (base64url, required if payload provided)
    # - `user_auth`: The subscriber's auth secret (base64url, required if payload provided)
    # - `ttl`: Time To Live in seconds (default: 28 days)
    # - `urgency`: Urgency level: very-low, low, normal, or high (default: normal)
    # - `topic`: Topic for message replacement
    #
    # Returns the HTTP response
    def send_notification(
      endpoint : String,
      audience : String? = nil,
      subject : String? = nil,
      private_key : KeyPair? = nil,
      payload : String? = nil,
      user_public_key : String? = nil,
      user_auth : String? = nil,
      ttl : Int32 = DEFAULT_TTL,
      urgency : String = DEFAULT_URGENCY,
      topic : String? = nil,
      headers : RequestHeaders? = nil
    ) : HTTP::Client::Response
      # Validate parameters
      validate_urgency!(urgency)

      # Validate encryption params if payload provided
      if payload && (!user_public_key || !user_auth)
        raise ValidationError.new("user_public_key and user_auth required when sending payload")
      end

      # Parse endpoint to get URI
      uri = URI.parse(endpoint)
      unless uri.scheme && uri.host
        raise ValidationError.new("Invalid endpoint URL: #{endpoint}")
      end

      # Determine audience from endpoint if not provided
      aud = audience || extract_audience(endpoint)

      # Create VAPID headers if credentials provided
      vapid_headers = if headers
                        headers
                      elsif private_key && subject
                        RequestHeaders.new(
                          audience: aud,
                          subject: subject,
                          private_key: private_key
                        )
                      else
                        raise ValidationError.new("Must provide either headers or (private_key and subject)")
                      end

      # Encrypt payload if provided
      encrypted_payload = nil
      crypto_key = nil
      encryption = nil

      if payload && user_public_key && user_auth
        result = Encryption.encrypt(payload, user_public_key, user_auth)
        encrypted_payload = String.new(result[:encrypted])
        crypto_key = result[:server_public_key]
        encryption = result[:salt]
      end

      # Build HTTP headers
      http_headers = build_headers(vapid_headers, ttl, urgency, topic, encrypted_payload, crypto_key, encryption)

      # Send the request
      execute_request(uri, http_headers, encrypted_payload)
    end

    # Extracts the audience (origin) from a push endpoint URL
    #
    # ## Example
    # ```
    # audience = client.extract_audience("https://fcm.googleapis.com/fcm/send/abc123")
    # # => "https://fcm.googleapis.com"
    # ```
    def extract_audience(endpoint : String) : String
      uri = URI.parse(endpoint)
      port_suffix = ""

      # Include port if non-default
      if uri.port &&
         !((uri.scheme == "https" && uri.port == 443) ||
           (uri.scheme == "http" && uri.port == 80))
        port_suffix = ":#{uri.port}"
      end

      "#{uri.scheme}://#{uri.host}#{port_suffix}"
    end

    private def build_headers(
      vapid_headers : RequestHeaders,
      ttl : Int32,
      urgency : String,
      topic : String?,
      payload : String?,
      crypto_key : String?,
      encryption : String?
    ) : HTTP::Headers
      headers = vapid_headers.to_http_headers

      # Add required Web Push headers
      headers["TTL"] = ttl.to_s
      headers["Urgency"] = urgency

      # Add optional topic for message replacement
      headers["Topic"] = topic if topic

      # Add content headers if there's a payload
      if payload
        headers["Content-Type"] = "application/octet-stream"
        headers["Content-Length"] = payload.bytesize.to_s
        headers["Content-Encoding"] = "aes128gcm"

        # For aes128gcm, salt and public key are embedded in the payload
        # No separate Crypto-Key or Encryption headers needed
      else
        headers["Content-Length"] = "0"
      end

      headers
    end

    private def execute_request(
      uri : URI,
      headers : HTTP::Headers,
      payload : String?
    ) : HTTP::Client::Response
      # Create HTTP client with configured timeouts
      client = HTTP::Client.new(uri)
      client.connect_timeout = @timeout
      client.read_timeout = @timeout

      # Make the POST request
      response = client.post(
        path: uri.path.presence || "/",
        headers: headers,
        body: payload
      )

      # Check for error responses
      unless response.success?
        error_msg = "Push request failed with status #{response.status_code}"
        if !response.body.empty?
          error_msg += " - Response: #{response.body}"
        end
        raise PushError.new(
          error_msg,
          status_code: response.status_code.to_i,
          response_body: response.body
        )
      end

      response
    rescue ex : IO::Error | Socket::Error
      raise PushError.new("Network error: #{ex.message}")
    rescue ex : PushError
      raise ex
    rescue ex
      raise PushError.new("Unexpected error: #{ex.message}")
    ensure
      client.try &.close
    end

    private def validate_urgency!(urgency : String)
      unless VALID_URGENCIES.includes?(urgency)
        raise ValidationError.new(
          "Invalid urgency: #{urgency}. Must be one of: #{VALID_URGENCIES.join(", ")}"
        )
      end
    end
  end
end
