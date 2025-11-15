require "../spec_helper"

describe Vapid::KeyPair do
  describe ".generate" do
    it "generates a valid ES256 key pair" do
      key_pair = Vapid::KeyPair.generate

      key_pair.should be_a(Vapid::KeyPair)
      key_pair.ec_key.should be_a(OpenSSL::PKey::EC)
    end

    it "generates different keys each time" do
      key1 = Vapid::KeyPair.generate
      key2 = Vapid::KeyPair.generate

      key1.private_key_pem.should_not eq(key2.private_key_pem)
      key1.public_key_base64.should_not eq(key2.public_key_base64)
    end

    it "generates keys that can sign and verify" do
      key_pair = Vapid::KeyPair.generate
      test_data = "test message"

      # Sign data
      signature = key_pair.to_openssl.sign(OpenSSL::Digest.new("SHA256"), test_data)

      # Verify signature
      verified = key_pair.to_openssl.verify(
        OpenSSL::Digest.new("SHA256"),
        signature,
        test_data
      )

      verified.should be_true
    end
  end

  describe ".from_pem" do
    it "loads a key pair from PEM string" do
      original = Vapid::KeyPair.generate
      pem = original.private_key_pem

      loaded = Vapid::KeyPair.from_pem(pem)

      loaded.private_key_pem.should eq(original.private_key_pem)
      loaded.public_key_base64.should eq(original.public_key_base64)
    end

    it "raises CryptoError for invalid PEM" do
      expect_raises(Vapid::CryptoError, /Failed to load key from PEM/) do
        Vapid::KeyPair.from_pem("invalid pem data")
      end
    end

    it "raises CryptoError for empty PEM" do
      expect_raises(Vapid::CryptoError, /Failed to load key from PEM/) do
        Vapid::KeyPair.from_pem("")
      end
    end
  end

  describe ".from_der" do
    it "loads a key pair from DER bytes" do
      original = Vapid::KeyPair.generate
      der = original.private_key_der

      loaded = Vapid::KeyPair.from_der(der)

      loaded.private_key_pem.should eq(original.private_key_pem)
      loaded.public_key_base64.should eq(original.public_key_base64)
    end

    it "raises CryptoError for invalid DER" do
      expect_raises(Vapid::CryptoError, /Failed to load key from DER/) do
        Vapid::KeyPair.from_der(Bytes.new(10))
      end
    end
  end

  describe "#public_key_bytes" do
    it "returns 65 bytes in uncompressed format" do
      key_pair = Vapid::KeyPair.generate
      bytes = key_pair.public_key_bytes

      bytes.size.should eq(65)
      bytes[0].should eq(0x04_u8) # Uncompressed format marker
    end

    it "returns consistent bytes for same key" do
      key_pair = Vapid::KeyPair.generate
      bytes1 = key_pair.public_key_bytes
      bytes2 = key_pair.public_key_bytes

      bytes1.should eq(bytes2)
    end
  end

  describe "#public_key_base64" do
    it "returns URL-safe Base64 without padding" do
      key_pair = Vapid::KeyPair.generate
      base64 = key_pair.public_key_base64

      base64.should_not be_empty
      base64.should_not contain("=") # No padding
      base64.should_not contain("+") # URL-safe
      base64.should_not contain("/") # URL-safe
    end

    it "can be decoded back to original bytes" do
      key_pair = Vapid::KeyPair.generate
      original_bytes = key_pair.public_key_bytes

      decoded = Base64.decode(key_pair.public_key_base64)
      decoded.should eq(original_bytes)
    end

    it "produces approximately 88 characters for P-256 key" do
      key_pair = Vapid::KeyPair.generate
      base64 = key_pair.public_key_base64

      # 65 bytes base64url encoded without padding should be ~87-88 chars
      base64.size.should be_close(87, 2)
    end
  end

  describe "#private_key_pem" do
    it "returns valid PEM format" do
      key_pair = Vapid::KeyPair.generate
      pem = key_pair.private_key_pem

      pem.should start_with("-----BEGIN EC PRIVATE KEY-----")
      pem.should end_with("-----END EC PRIVATE KEY-----\n")
    end

    it "can be reloaded without data loss" do
      original = Vapid::KeyPair.generate
      pem = original.private_key_pem
      reloaded = Vapid::KeyPair.from_pem(pem)

      original.public_key_bytes.should eq(reloaded.public_key_bytes)
    end
  end

  describe "#private_key_der" do
    it "returns non-empty DER bytes" do
      key_pair = Vapid::KeyPair.generate
      der = key_pair.private_key_der

      der.should_not be_empty
      der.should be_a(Bytes)
    end

    it "can be reloaded without data loss" do
      original = Vapid::KeyPair.generate
      der = original.private_key_der
      reloaded = Vapid::KeyPair.from_der(der)

      original.public_key_bytes.should eq(reloaded.public_key_bytes)
    end
  end

  describe "round-trip serialization" do
    it "preserves key data through PEM export/import" do
      original = Vapid::KeyPair.generate
      pem = original.private_key_pem
      restored = Vapid::KeyPair.from_pem(pem)

      # Sign some data with original and verify with restored
      test_data = "test message"
      original_sig = original.to_openssl.sign(OpenSSL::Digest.new("SHA256"), test_data)

      # Verification should succeed
      restored.to_openssl.verify(
        OpenSSL::Digest.new("SHA256"),
        original_sig,
        test_data
      ).should be_true
    end

    it "preserves key data through DER export/import" do
      original = Vapid::KeyPair.generate
      der = original.private_key_der
      restored = Vapid::KeyPair.from_der(der)

      # Sign some data with original and verify with restored
      test_data = "test message"
      original_sig = original.to_openssl.sign(OpenSSL::Digest.new("SHA256"), test_data)

      # Verification should succeed
      restored.to_openssl.verify(
        OpenSSL::Digest.new("SHA256"),
        original_sig,
        test_data
      ).should be_true
    end
  end

end
