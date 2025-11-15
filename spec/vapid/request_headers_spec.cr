require "../spec_helper"

describe Vapid::RequestHeaders do
  describe "#initialize" do
    it "creates headers with required parameters" do
      key_pair = test_key_pair
      audience = test_audience
      subject = test_subject

      headers = Vapid::RequestHeaders.new(
        audience: audience,
        subject: subject,
        private_key: key_pair
      )

      headers.should be_a(Vapid::RequestHeaders)
      headers.audience.should eq(audience)
      headers.subject.should eq(subject)
    end

    it "generates a valid JWT token" do
      key_pair = test_key_pair
      audience = test_audience
      subject = test_subject

      headers = Vapid::RequestHeaders.new(
        audience: audience,
        subject: subject,
        private_key: key_pair
      )

      headers.jwt_token.should_not be_empty
      headers.jwt_token.split('.').size.should eq(3)
    end
  end

  describe "#authorization_header" do
    it "returns properly formatted vapid header" do
      key_pair = test_key_pair
      audience = test_audience
      subject = test_subject

      headers = Vapid::RequestHeaders.new(
        audience: audience,
        subject: subject,
        private_key: key_pair
      )

      auth_header = headers.authorization_header

      auth_header.should start_with("vapid t=")
      auth_header.should contain(", k=")
    end

    it "follows RFC 8292 format exactly" do
      key_pair = test_key_pair
      audience = test_audience
      subject = test_subject

      headers = Vapid::RequestHeaders.new(
        audience: audience,
        subject: subject,
        private_key: key_pair
      )

      auth_header = headers.authorization_header

      auth_header.should match(/^vapid t=.+, k=.+$/)
    end
  end

  describe "#crypto_key_header" do
    it "returns properly formatted crypto-key header" do
      key_pair = test_key_pair
      audience = test_audience
      subject = test_subject

      headers = Vapid::RequestHeaders.new(
        audience: audience,
        subject: subject,
        private_key: key_pair
      )

      crypto_key = headers.crypto_key_header

      crypto_key.should start_with("p256ecdsa=")
    end
  end

  describe "#to_h" do
    it "returns a Hash with both headers" do
      key_pair = test_key_pair
      audience = test_audience
      subject = test_subject

      headers = Vapid::RequestHeaders.new(
        audience: audience,
        subject: subject,
        private_key: key_pair
      )

      hash = headers.to_h

      hash.should be_a(Hash(String, String))
      hash.size.should eq(2)
      hash.has_key?("Authorization").should be_true
      hash.has_key?("Crypto-Key").should be_true
    end
  end
end
