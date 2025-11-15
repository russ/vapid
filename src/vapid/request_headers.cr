module Vapid
  # Generates the required HTTP headers for VAPID-authenticated push requests.
  #
  # ## Usage
  #
  # ```
  # key_pair = Vapid::KeyPair.generate
  #
  # headers = Vapid::RequestHeaders.new(
  #   audience: "https://fcm.googleapis.com",
  #   subject: "mailto:admin@example.com",
  #   private_key: key_pair
  # )
  #
  # # Get headers as a hash
  # http_headers = headers.to_h
  # # => {
  # #   "Authorization" => "vapid t=<jwt>, k=<public_key>",
  # #   "Crypto-Key" => "p256ecdsa=<public_key>"
  # # }
  # ```
  class RequestHeaders
    getter audience : String
    getter subject : String
    getter jwt_token : String
    getter public_key : String

    # Creates VAPID request headers
    #
    # ## Parameters
    # - `audience`: The origin of the push service
    # - `subject`: Contact information (mailto: or https: URL)
    # - `private_key`: KeyPair for signing
    # - `expiration`: Token validity period (default: 12 hours)
    def initialize(
      @audience : String,
      @subject : String,
      private_key : KeyPair,
      expiration : Time::Span = JWT::DEFAULT_EXPIRATION
    )
      @jwt_token = JWT.encode(
        audience: @audience,
        subject: @subject,
        private_key: private_key,
        expiration: expiration
      )
      @public_key = private_key.public_key_base64
    end

    # Returns the Authorization header value
    #
    # Format: "vapid t=<jwt_token>, k=<public_key_base64>"
    def authorization_header : String
      "vapid t=#{@jwt_token}, k=#{@public_key}"
    end

    # Returns the Crypto-Key header value
    #
    # Format: "p256ecdsa=<public_key_base64>"
    #
    # Note: This header may be deprecated in favor of the Authorization header
    # but is still supported by many push services
    def crypto_key_header : String
      "p256ecdsa=#{@public_key}"
    end

    # Returns headers as a Hash suitable for HTTP::Headers
    #
    # ```
    # headers = request_headers.to_h
    # HTTP::Client.post(url, headers: HTTP::Headers.new(headers), body: payload)
    # ```
    def to_h : Hash(String, String)
      {
        "Authorization" => authorization_header,
        "Crypto-Key"    => crypto_key_header,
      }
    end

    # Returns headers as HTTP::Headers object
    def to_http_headers : HTTP::Headers
      HTTP::Headers{
        "Authorization" => authorization_header,
        "Crypto-Key"    => crypto_key_header,
      }
    end
  end
end
