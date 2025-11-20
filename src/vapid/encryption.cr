require "openssl"
require "openssl_ext"
require "base64"
require "digest/sha256"

# Additional LibCrypto bindings for ECDH and AES-GCM
lib LibCrypto
  fun ecdh_compute_key = ECDH_compute_key(out : UInt8*, outlen : LibC::SizeT, pub_key : Void*, ecdh : Void*, kdf : Void*) : LibC::Int
  fun ec_group_get_degree = EC_GROUP_get_degree(group : Void*) : LibC::Int

  # EVP cipher functions
  fun evp_cipher_ctx_new = EVP_CIPHER_CTX_new : Void*
  fun evp_cipher_ctx_free = EVP_CIPHER_CTX_free(ctx : Void*)
  fun evp_get_cipherbyname = EVP_get_cipherbyname(name : LibC::Char*) : Void*
  fun evp_encryptinit_ex = EVP_EncryptInit_ex(ctx : Void*, type : Void*, impl : Void*, key : UInt8*, iv : UInt8*) : LibC::Int
  fun evp_encryptupdate = EVP_EncryptUpdate(ctx : Void*, out : UInt8*, outl : LibC::Int*, in : UInt8*, inl : LibC::Int) : LibC::Int
  fun evp_encryptfinal_ex = EVP_EncryptFinal_ex(ctx : Void*, out : UInt8*, outl : LibC::Int*) : LibC::Int
  fun evp_cipher_ctx_ctrl = EVP_CIPHER_CTX_ctrl(ctx : Void*, type : LibC::Int, arg : LibC::Int, ptr : Void*) : LibC::Int

  # GCM control constants
  EVP_CTRL_GCM_SET_IVLEN = 0x9
  EVP_CTRL_GCM_GET_TAG = 0x10
end

module Vapid
  # Implements Web Push Message Encryption (RFC 8291)
  # using the aes128gcm content encoding scheme
  class Encryption
    # Maximum payload size for encrypted push messages
    MAX_PAYLOAD_SIZE = 3993

    # Encrypts a payload for web push using aes128gcm encoding
    #
    # ## Parameters
    # - `payload`: The plaintext message to encrypt (JSON string)
    # - `user_public_key`: The subscriber's p256dh key (base64url encoded)
    # - `user_auth`: The subscriber's auth secret (base64url encoded)
    #
    # ## Returns
    # A tuple containing:
    # - encrypted_payload: The encrypted message bytes
    # - salt: The salt used (base64url encoded)
    # - server_public_key: The ephemeral server public key (base64url encoded)
    def self.encrypt(
      payload : String,
      user_public_key : String,
      user_auth : String
    ) : {encrypted: Bytes, salt: String, server_public_key: String}
      # Validate payload size
      if payload.bytesize > MAX_PAYLOAD_SIZE
        raise CryptoError.new("Payload too large: #{payload.bytesize} bytes (max: #{MAX_PAYLOAD_SIZE})")
      end

      # Decode user's keys
      ua_public = Base64.decode(user_public_key)
      auth_secret = Base64.decode(user_auth)

      # Generate ephemeral server key pair
      server_key = KeyPair.generate

      # Generate random salt (16 bytes)
      salt = Random::Secure.random_bytes(16)

      # Perform ECDH to get shared secret
      shared_secret = perform_ecdh(server_key.ec_key, ua_public)

      # Derive the Input Keying Material (IKM) using HKDF
      # RFC 8291: PRK = HKDF-Extract(auth_secret, shared_secret)
      # RFC 8291: IKM = HKDF-Expand(PRK, key_info, 32)
      key_info = build_key_info(ua_public, server_key.public_key_bytes)
      prk = hkdf_extract(auth_secret, shared_secret)
      ikm = hkdf_expand(prk, key_info, 32)

      # Derive content encryption key (CEK) - RFC 8291 Section 3.3
      # CEK = HKDF-Expand(PRK, cek_info, 16)
      # where PRK = HKDF-Extract(salt, IKM)
      # and cek_info = "Content-Encoding: aes128gcm" || 0x00
      cek_info = "Content-Encoding: aes128gcm\x00".to_slice
      cek = hkdf(salt, ikm, cek_info, 16)

      # Derive nonce - RFC 8291 Section 3.3
      # nonce = HKDF-Expand(PRK, nonce_info, 12)
      # where nonce_info = "Content-Encoding: nonce" || 0x00
      nonce_info = "Content-Encoding: nonce\x00".to_slice
      nonce = hkdf(salt, ikm, nonce_info, 12)

      # Prepare plaintext with padding
      padded_payload = add_padding(payload.to_slice)

      # Encrypt using AES-128-GCM via LibCrypto
      ctx = LibCrypto.evp_cipher_ctx_new
      raise CryptoError.new("Failed to create cipher context") if ctx.null?

      begin
        # Initialize cipher for encryption
        cipher = LibCrypto.evp_get_cipherbyname("aes-128-gcm")
        raise CryptoError.new("Failed to get AES-128-GCM cipher") if cipher.null?

        ret = LibCrypto.evp_encryptinit_ex(ctx, cipher, nil, nil, nil)
        raise CryptoError.new("Failed to init encrypt") if ret != 1

        # Set nonce length (12 bytes for GCM)
        ret = LibCrypto.evp_cipher_ctx_ctrl(ctx, LibCrypto::EVP_CTRL_GCM_SET_IVLEN, 12, nil)
        raise CryptoError.new("Failed to set IV length") if ret != 1

        # Set key and IV
        ret = LibCrypto.evp_encryptinit_ex(ctx, nil, nil, cek.to_unsafe, nonce.to_unsafe)
        raise CryptoError.new("Failed to set key and IV") if ret != 1

        # Encrypt the payload
        encrypted = Bytes.new(padded_payload.size + 16) # +16 for potential padding
        out_len = 0
        ret = LibCrypto.evp_encryptupdate(ctx, encrypted.to_unsafe, pointerof(out_len), padded_payload.to_unsafe, padded_payload.size)
        raise CryptoError.new("Failed to encrypt") if ret != 1

        # Finalize encryption
        final_len = 0
        ret = LibCrypto.evp_encryptfinal_ex(ctx, encrypted.to_unsafe + out_len, pointerof(final_len))
        raise CryptoError.new("Failed to finalize encryption") if ret != 1

        total_len = out_len + final_len

        # Get authentication tag (16 bytes for GCM)
        tag = Bytes.new(16)
        ret = LibCrypto.evp_cipher_ctx_ctrl(ctx, LibCrypto::EVP_CTRL_GCM_GET_TAG, 16, tag.to_unsafe.as(Void*))
        raise CryptoError.new("Failed to get auth tag") if ret != 1

        # Concatenate encrypted data and tag
        result = Bytes.new(total_len + 16)
        encrypted[0, total_len].copy_to(result)
        tag.copy_to(result + total_len)
      ensure
        LibCrypto.evp_cipher_ctx_free(ctx)
      end

      # Build the aes128gcm payload format (RFC 8291):
      # salt (16 bytes) || rs (4 bytes) || idlen (1 byte) || keyid (idlen bytes) || ciphertext
      server_public_bytes = server_key.public_key_bytes
      record_size = 4096_u32 # Standard record size

      final_payload = IO::Memory.new
      final_payload.write(salt)                                        # 16 bytes: salt
      final_payload.write_bytes(record_size, IO::ByteFormat::BigEndian) # 4 bytes: record size
      final_payload.write_byte(server_public_bytes.size.to_u8)        # 1 byte: key ID length (65 for uncompressed P-256)
      final_payload.write(server_public_bytes)                         # 65 bytes: server public key
      final_payload.write(result)                                      # encrypted data + tag

      {
        encrypted:         final_payload.to_slice,
        salt:              Base64.urlsafe_encode(salt, padding: false),
        server_public_key: server_key.public_key_base64,
      }
    end

    # Performs ECDH key agreement using OpenSSL bindings (OpenSSL 3.x)
    private def self.perform_ecdh(server_key : OpenSSL::PKey::EC, user_public_bytes : Bytes) : Bytes
      # Load peer's public key from bytes
      peer_key = OpenSSL::PKey::EC.from_public_bytes(user_public_bytes, "P-256")

      # Compute shared secret using openssl_ext (requires 2.8.2+)
      OpenSSL::PKey::EC.compute_shared_secret(server_key, peer_key)
    rescue ex : OpenSSL::Error
      raise CryptoError.new("ECDH key agreement failed: #{ex.message}")
    end

    # HKDF extract step
    private def self.hkdf_extract(salt : Bytes, ikm : Bytes) : Bytes
      OpenSSL::HMAC.digest(:sha256, salt, ikm)
    end

    # HKDF expand step
    private def self.hkdf_expand(prk : Bytes, info : Bytes, length : Int32) : Bytes
      output = Bytes.new(length)
      iterations = (length.to_f / 32).ceil.to_i
      previous = Bytes.empty
      offset = 0

      (1..iterations).each do |i|
        hmac_input = IO::Memory.new
        hmac_input.write(previous)
        hmac_input.write(info)
        hmac_input.write_byte(i.to_u8)

        current = OpenSSL::HMAC.digest(:sha256, prk, hmac_input.to_slice)

        copy_len = Math.min(length - offset, 32)
        current[0, copy_len].copy_to(output + offset)

        offset += copy_len
        previous = current
      end

      output
    end

    # Full HKDF (extract + expand)
    private def self.hkdf(salt : Bytes, ikm : Bytes, info : Bytes, length : Int32) : Bytes
      prk = hkdf_extract(salt, ikm)
      hkdf_expand(prk, info, length)
    end

    # Builds key_info parameter for deriving IKM per RFC 8291
    # key_info = "WebPush: info" || 0x00 || ua_public || as_public
    private def self.build_key_info(ua_public : Bytes, server_public : Bytes) : Bytes
      io = IO::Memory.new
      io.write("WebPush: info\x00".to_slice)
      io.write(ua_public)
      io.write(server_public)
      io.to_slice
    end

    # Adds padding to the payload for aes128gcm
    # RFC 8188: content || delimiter (0x02) || padding (0x00*)
    private def self.add_padding(payload : Bytes) : Bytes
      # For aes128gcm, delimiter comes AFTER the content
      padded = Bytes.new(payload.size + 1)

      # Copy content FIRST
      payload.copy_to(padded)

      # Add delimiter AFTER content (0x02 for final/only record)
      padded[payload.size] = 0x02_u8

      padded
    end
  end
end
