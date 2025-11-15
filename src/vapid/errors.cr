module Vapid
  # Base error class for all VAPID-related errors
  class Error < Exception
  end

  # Raised when key generation or cryptographic operations fail
  class CryptoError < Error
  end

  # Raised when JWT encoding or signing fails
  class JWTError < Error
  end

  # Raised when HTTP requests to push services fail
  class PushError < Error
    getter status_code : Int32?
    getter response_body : String?

    def initialize(message : String, @status_code : Int32? = nil, @response_body : String? = nil)
      super(message)
    end
  end

  # Raised when invalid parameters are provided
  class ValidationError < Error
  end
end
