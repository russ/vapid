require "../spec_helper"

describe Vapid::RequestHeaders do
  
  
  

  describe "#initialize" do
    it "creates headers with required parameters" do
      headers = Vapid::RequestHeaders.new(
        test_audience: test_audience,
        test_subject: test_subject,
        private_key: test_key_pair
      )

      headers.should be_a(Vapid::RequestHeaders)
      headers.test_audience.should eq(test_audience)
      headers.test_subject.should eq(test_subject)
    end

    it "generates a valid JWT token" do
      headers = Vapid::RequestHeaders.new(
        test_audience: test_audience,
        test_subject: test_subject,
        private_key: test_key_pair
      )

      headers.jwt_token.should_not be_empty
      headers.jwt_token.split('.').size.should eq(3)
    end

    it "includes public key in base64url format" do
      headers = Vapid::RequestHeaders.new(
        test_audience: test_audience,
        test_subject: test_subject,
        private_key: test_key_pair
      )

      headers.public_key.should_not be_empty
      headers.public_key.should_not contain("=")
      headers.public_key.should_not contain("+")
      headers.public_key.should_not contain("/")
    end

    it "accepts custom expiration time" do
      headers = Vapid::RequestHeaders.new(
        test_audience: test_audience,
        test_subject: test_subject,
        private_key: test_key_pair,
        expiration: 6.hours
      )

      # Decode the JWT to verify expiration
      payload = Vapid::JWT.decode(headers.jwt_token, test_key_pair)
      exp_time = Time.unix(payload["exp"].as_i64)
      expected_time = Time.utc + 6.hours

      (exp_time - expected_time).abs.should be < 5.seconds
    end
  end

  describe "#authorization_header" do
    it "returns properly formatted vapid header" do
      headers = Vapid::RequestHeaders.new(
        test_audience: test_audience,
        test_subject: test_subject,
        private_key: test_key_pair
      )

      auth_header = headers.authorization_header

      auth_header.should start_with("vapid t=")
      auth_header.should contain(", k=")
    end

    it "includes JWT token in header" do
      headers = Vapid::RequestHeaders.new(
        test_audience: test_audience,
        test_subject: test_subject,
        private_key: test_key_pair
      )

      auth_header = headers.authorization_header

      auth_header.should contain(headers.jwt_token)
    end

    it "includes public key in header" do
      headers = Vapid::RequestHeaders.new(
        test_audience: test_audience,
        test_subject: test_subject,
        private_key: test_key_pair
      )

      auth_header = headers.authorization_header

      auth_header.should contain(headers.public_key)
    end

    it "follows RFC 8292 format exactly" do
      headers = Vapid::RequestHeaders.new(
        test_audience: test_audience,
        test_subject: test_subject,
        private_key: test_key_pair
      )

      auth_header = headers.authorization_header

      # Should match: vapid t=<token>, k=<key>
      auth_header.should match(/^vapid t=.+, k=.+$/)
    end

    it "does not include quotes around values" do
      headers = Vapid::RequestHeaders.new(
        test_audience: test_audience,
        test_subject: test_subject,
        private_key: test_key_pair
      )

      auth_header = headers.authorization_header

      auth_header.should_not contain("\"")
      auth_header.should_not contain("'")
    end
  end

  describe "#crypto_key_header" do
    it "returns properly formatted crypto-key header" do
      headers = Vapid::RequestHeaders.new(
        test_audience: test_audience,
        test_subject: test_subject,
        private_key: test_key_pair
      )

      crypto_key = headers.crypto_key_header

      crypto_key.should start_with("p256ecdsa=")
    end

    it "includes public key in header" do
      headers = Vapid::RequestHeaders.new(
        test_audience: test_audience,
        test_subject: test_subject,
        private_key: test_key_pair
      )

      crypto_key = headers.crypto_key_header

      crypto_key.should contain(headers.public_key)
    end

    it "does not include padding in public key" do
      headers = Vapid::RequestHeaders.new(
        test_audience: test_audience,
        test_subject: test_subject,
        private_key: test_key_pair
      )

      crypto_key = headers.crypto_key_header

      crypto_key.should_not contain("=")
    end
  end

  describe "#to_h" do
    it "returns a Hash with both headers" do
      headers = Vapid::RequestHeaders.new(
        test_audience: test_audience,
        test_subject: test_subject,
        private_key: test_key_pair
      )

      hash = headers.to_h

      hash.should be_a(Hash(String, String))
      hash.size.should eq(2)
    end

    it "includes Authorization header" do
      headers = Vapid::RequestHeaders.new(
        test_audience: test_audience,
        test_subject: test_subject,
        private_key: test_key_pair
      )

      hash = headers.to_h

      hash.has_key?("Authorization").should be_true
      hash["Authorization"].should eq(headers.authorization_header)
    end

    it "includes Crypto-Key header" do
      headers = Vapid::RequestHeaders.new(
        test_audience: test_audience,
        test_subject: test_subject,
        private_key: test_key_pair
      )

      hash = headers.to_h

      hash.has_key?("Crypto-Key").should be_true
      hash["Crypto-Key"].should eq(headers.crypto_key_header)
    end
  end

  describe "#to_http_headers" do
    it "returns HTTP::Headers object" do
      headers = Vapid::RequestHeaders.new(
        test_audience: test_audience,
        test_subject: test_subject,
        private_key: test_key_pair
      )

      http_headers = headers.to_http_headers

      http_headers.should be_a(HTTP::Headers)
    end

    it "includes Authorization header" do
      headers = Vapid::RequestHeaders.new(
        test_audience: test_audience,
        test_subject: test_subject,
        private_key: test_key_pair
      )

      http_headers = headers.to_http_headers

      http_headers["Authorization"].should eq(headers.authorization_header)
    end

    it "includes Crypto-Key header" do
      headers = Vapid::RequestHeaders.new(
        test_audience: test_audience,
        test_subject: test_subject,
        private_key: test_key_pair
      )

      http_headers = headers.to_http_headers

      http_headers["Crypto-Key"].should eq(headers.crypto_key_header)
    end
  end

  describe "integration with JWT" do
    it "creates valid JWT that can be verified" do
      headers = Vapid::RequestHeaders.new(
        test_audience: test_audience,
        test_subject: test_subject,
        private_key: test_key_pair
      )

      # Should be able to decode the JWT with the same key
      payload = Vapid::JWT.decode(headers.jwt_token, test_key_pair)

      payload["aud"].as_s.should eq(test_audience)
      payload["sub"].as_s.should eq(test_subject)
    end

    it "public key matches key pair's public key" do
      headers = Vapid::RequestHeaders.new(
        test_audience: test_audience,
        test_subject: test_subject,
        private_key: test_key_pair
      )

      headers.public_key.should eq(test_key_pair.public_key_base64)
    end
  end

  describe "edge cases" do
    it "handles test_audience with port number" do
      headers = Vapid::RequestHeaders.new(
        test_audience: "https://example.com:8443",
        test_subject: test_subject,
        private_key: test_key_pair
      )

      headers.test_audience.should eq("https://example.com:8443")
    end

    it "handles complex test_subject URLs" do
      headers = Vapid::RequestHeaders.new(
        test_audience: test_audience,
        test_subject: "https://example.com/contact/admin?source=push",
        private_key: test_key_pair
      )

      headers.test_subject.should eq("https://example.com/contact/admin?source=push")
    end

    it "handles minimum expiration time" do
      headers = Vapid::RequestHeaders.new(
        test_audience: test_audience,
        test_subject: test_subject,
        private_key: test_key_pair,
        expiration: 1.second
      )

      headers.jwt_token.should_not be_empty
    end

    it "handles maximum expiration time" do
      headers = Vapid::RequestHeaders.new(
        test_audience: test_audience,
        test_subject: test_subject,
        private_key: test_key_pair,
        expiration: 24.hours
      )

      headers.jwt_token.should_not be_empty
    end
  end
end
