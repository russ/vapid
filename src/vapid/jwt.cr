require "jwt"

module Vapid
  # Creates and signs JWT tokens for VAPID authentication.
  #
  # VAPID requires JWT tokens with specific claims:
  # - aud: The origin of the push service
  # - exp: Expiration time (max 24 hours from now)
  # - sub: Contact information (mailto: or https: URL)
  #
  # ## Usage
  #
  # ```
  # key_pair = Vapid::KeyPair.generate
  #
  # token = Vapid::JWT.encode(
  #   audience: "https://fcm.googleapis.com",
  #   subject: "mailto:admin@example.com",
  #   private_key: key_pair,
  #   expiration: 12.hours
  # )
  # ```
  module JWT
    extend self

    # Default expiration time (12 hours)
    DEFAULT_EXPIRATION = Time::Span.new(hours: 12)

    # Maximum allowed expiration time per VAPID spec (24 hours)
    MAX_EXPIRATION = Time::Span.new(hours: 24)

    # Encodes and signs a VAPID JWT token
    #
    # ## Parameters
    # - `audience`: The origin of the push service (e.g., "https://fcm.googleapis.com")
    # - `subject`: Contact info as mailto: or https: URL
    # - `private_key`: The KeyPair to sign with
    # - `expiration`: How long the token is valid (default: 12 hours, max: 24 hours)
    # - `extra_claims`: Optional additional JWT claims
    #
    # Returns the encoded JWT token string
    def encode(
      audience : String,
      subject : String,
      private_key : KeyPair,
      expiration : Time::Span = DEFAULT_EXPIRATION,
      extra_claims : Hash(String, String | Int64)? = nil
    ) : String
      validate_params!(audience, subject, expiration)

      exp_time = Time.utc + expiration

      claims = {
        "aud" => audience,
        "exp" => exp_time.to_unix,
        "sub" => subject,
      }

      # Merge any extra claims
      if extra_claims
        extra_claims.each do |key, value|
          claims[key] = value
        end
      end

      # Use the JWT shard to encode with ES256
      # The JWT library expects the private key in PEM format
      ::JWT.encode(claims, private_key.private_key_pem, ::JWT::Algorithm::ES256)
    rescue ex : ::JWT::Error
      raise JWTError.new("Failed to encode JWT: #{ex.message}")
    rescue ex
      raise JWTError.new("Unexpected error encoding JWT: #{ex.message}")
    end

    # Decodes and verifies a VAPID JWT token (for testing/validation)
    #
    # Returns the decoded payload as a Hash
    def decode(token : String, public_key : KeyPair) : Hash(String, JSON::Any)
      # The JWT library expects the public key in PEM format
      payload, _header = ::JWT.decode(token, public_key.private_key_pem, ::JWT::Algorithm::ES256)
      payload
    rescue ex : ::JWT::VerificationError
      raise JWTError.new("JWT verification failed: #{ex.message}")
    rescue ex : ::JWT::DecodeError
      raise JWTError.new("Failed to decode JWT: #{ex.message}")
    end

    private def validate_params!(audience : String, subject : String, expiration : Time::Span)
      if audience.empty?
        raise ValidationError.new("Audience cannot be empty")
      end

      unless audience.starts_with?("https://") || audience.starts_with?("http://")
        raise ValidationError.new("Audience must be a valid URL")
      end

      if subject.empty?
        raise ValidationError.new("Subject cannot be empty")
      end

      unless subject.starts_with?("mailto:") || subject.starts_with?("https://")
        raise ValidationError.new("Subject must be a mailto: or https: URL")
      end

      if expiration > MAX_EXPIRATION
        raise ValidationError.new("Expiration cannot exceed 24 hours")
      end

      if expiration <= Time::Span.zero
        raise ValidationError.new("Expiration must be positive")
      end
    end
  end
end
