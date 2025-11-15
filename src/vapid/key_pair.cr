require "openssl"
require "openssl_ext"
require "base64"

module Vapid
  # Represents an ES256 (ECDSA using P-256 curve and SHA-256) key pair
  # used for VAPID authentication.
  #
  # ## Usage
  #
  # ```
  # # Generate a new key pair
  # key_pair = Vapid::KeyPair.generate
  #
  # # Access keys in various formats
  # puts key_pair.public_key_bytes    # Raw bytes
  # puts key_pair.public_key_base64   # URL-safe Base64
  # puts key_pair.private_key_pem     # PEM format
  #
  # # Load from existing private key
  # key_pair = Vapid::KeyPair.from_pem(pem_string)
  # ```
  class KeyPair
    getter ec_key : OpenSSL::PKey::EC

    # Creates a KeyPair from an existing OpenSSL EC key
    def initialize(@ec_key : OpenSSL::PKey::EC)
    end

    # Generates a new ES256 key pair using the prime256v1 (P-256) curve
    #
    # ```
    # key_pair = Vapid::KeyPair.generate
    # ```
    def self.generate : KeyPair
      # Try different curve names that OpenSSL might recognize for P-256
      curve_names = ["secp256r1", "prime256v1", "P-256"]

      curve_names.each do |curve_name|
        begin
          ec_key = OpenSSL::PKey::EC.generate(curve_name)
          return new(ec_key)
        rescue
          # Try next curve name
        end
      end

      raise CryptoError.new("Failed to generate P-256 key pair. None of the curve names worked: #{curve_names.join(", ")}")
    end

    # Loads a KeyPair from a PEM-encoded private key string
    #
    # ```
    # pem = File.read("private_key.pem")
    # key_pair = Vapid::KeyPair.from_pem(pem)
    # ```
    def self.from_pem(pem : String) : KeyPair
      ec_key = OpenSSL::PKey::EC.new(pem)
      new(ec_key)
    rescue ex : OpenSSL::Error
      raise CryptoError.new("Failed to load key from PEM: #{ex.message}")
    end

    # Loads a KeyPair from a DER-encoded private key
    def self.from_der(der : Bytes) : KeyPair
      # Convert DER bytes to string and load
      ec_key = OpenSSL::PKey::EC.new(String.new(der))
      new(ec_key)
    rescue ex : OpenSSL::Error
      raise CryptoError.new("Failed to load key from DER: #{ex.message}")
    end

    # Returns the private key in PEM format
    #
    # ```
    # pem = key_pair.private_key_pem
    # File.write("private_key.pem", pem)
    # ```
    def private_key_pem : String
      @ec_key.to_pem
    rescue ex : OpenSSL::Error
      raise CryptoError.new("Failed to export private key as PEM: #{ex.message}")
    end

    # Returns the private key in DER format
    def private_key_der : Bytes
      @ec_key.to_der.to_slice
    rescue ex : OpenSSL::Error
      raise CryptoError.new("Failed to export private key as DER: #{ex.message}")
    end

    # Returns the raw public key bytes in uncompressed format (65 bytes)
    # Format: 0x04 || X || Y where X and Y are 32-byte coordinates
    def public_key_bytes : Bytes
      # Use LibCrypto to convert EC point to uncompressed format bytes
      ec_key_ptr = @ec_key.to_unsafe
      group = LibCrypto.ec_key_get0_group(ec_key_ptr)
      point = LibCrypto.ec_key_get0_public_key(ec_key_ptr)

      # Get the size needed for the uncompressed point
      size = LibCrypto.ec_point_point2oct(group, point, LibCrypto::PointConversionForm::UNCOMPRESSED, nil, 0, nil)
      raise CryptoError.new("Failed to get public key size") if size == 0

      # Allocate buffer and get the actual bytes
      buffer = Bytes.new(size)
      result = LibCrypto.ec_point_point2oct(group, point, LibCrypto::PointConversionForm::UNCOMPRESSED, buffer, size, nil)
      raise CryptoError.new("Failed to convert public key to bytes") if result == 0

      buffer
    rescue ex : OpenSSL::Error
      raise CryptoError.new("Failed to export public key bytes: #{ex.message}")
    rescue ex
      raise CryptoError.new("Failed to export public key bytes: #{ex.message}")
    end

    # Returns the public key in URL-safe Base64 format (without padding)
    # This format is used in the 'p256ecdsa' header for VAPID
    #
    # ```
    # public_key = key_pair.public_key_base64
    # # => "BKj3v..."
    # ```
    def public_key_base64 : String
      Base64.urlsafe_encode(public_key_bytes, padding: false)
    end

    # Returns the OpenSSL EC key for advanced usage
    def to_openssl : OpenSSL::PKey::EC
      @ec_key
    end
  end
end
