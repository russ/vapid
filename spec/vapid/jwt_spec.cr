require "../spec_helper"

describe Vapid::JWT do
  describe ".encode" do
    it "generates a valid JWT token" do
      key_pair = test_key_pair
      audience = test_audience
      subject = test_subject

      token = Vapid::JWT.encode(
        audience: audience,
        subject: subject,
        private_key: key_pair
      )

      token.should be_a(String)
      token.should_not be_empty
      token.split('.').size.should eq(3)
    end

    it "includes required VAPID claims" do
      key_pair = test_key_pair
      audience = test_audience
      subject = test_subject

      token = Vapid::JWT.encode(
        audience: audience,
        subject: subject,
        private_key: key_pair
      )

      payload = Vapid::JWT.decode(token, key_pair)

      payload["aud"].as_s.should eq(audience)
      payload["sub"].as_s.should eq(subject)
      payload["exp"].should be_a(JSON::Any)
      payload["exp"].as_i64.should be > Time.utc.to_unix
    end

    it "sets expiration correctly" do
      key_pair = test_key_pair
      audience = test_audience
      subject = test_subject
      expiration = 1.hour

      token = Vapid::JWT.encode(
        audience: audience,
        subject: subject,
        private_key: key_pair,
        expiration: expiration
      )

      payload = Vapid::JWT.decode(token, key_pair)
      exp_time = Time.unix(payload["exp"].as_i64)
      expected_time = Time.utc + expiration

      (exp_time - expected_time).abs.should be < 5.seconds
    end

    it "rejects empty audience" do
      key_pair = test_key_pair
      subject = test_subject

      expect_raises(Vapid::ValidationError, /Audience cannot be empty/) do
        Vapid::JWT.encode(
          audience: "",
          subject: subject,
          private_key: key_pair
        )
      end
    end

    it "rejects invalid subject format" do
      key_pair = test_key_pair
      audience = test_audience

      expect_raises(Vapid::ValidationError, /must be a mailto: or https: URL/) do
        Vapid::JWT.encode(
          audience: audience,
          subject: "invalid",
          private_key: key_pair
        )
      end
    end

    it "rejects expiration over 24 hours" do
      key_pair = test_key_pair
      audience = test_audience
      subject = test_subject

      expect_raises(Vapid::ValidationError, /cannot exceed 24 hours/) do
        Vapid::JWT.encode(
          audience: audience,
          subject: subject,
          private_key: key_pair,
          expiration: 25.hours
        )
      end
    end
  end

  describe ".decode" do
    it "decodes and verifies a valid token" do
      key_pair = test_key_pair
      audience = test_audience
      subject = test_subject

      token = Vapid::JWT.encode(
        audience: audience,
        subject: subject,
        private_key: key_pair
      )

      payload = Vapid::JWT.decode(token, key_pair)
      payload.should be_a(Hash(String, JSON::Any))
    end

    it "raises JWTError for invalid signature" do
      key_pair = test_key_pair
      wrong_key = test_key_pair
      audience = test_audience
      subject = test_subject

      token = Vapid::JWT.encode(
        audience: audience,
        subject: subject,
        private_key: key_pair
      )

      expect_raises(Vapid::JWTError, /verification failed/) do
        Vapid::JWT.decode(token, wrong_key)
      end
    end
  end
end
