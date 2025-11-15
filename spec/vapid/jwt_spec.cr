require "../spec_helper"

describe Vapid::JWT do
  
  
  

  describe ".encode" do
    it "generates a valid JWT token" do
      token = Vapid::JWT.encode(
        test_audience: test_audience,
        test_subject: test_subject,
        private_key: test_key_pair
      )

      token.should be_a(String)
      token.should_not be_empty

      # JWT should have 3 parts separated by dots
      parts = token.split('.')
      parts.size.should eq(3)
    end

    it "includes required VAPID claims" do
      token = Vapid::JWT.encode(
        test_audience: test_audience,
        test_subject: test_subject,
        private_key: test_key_pair
      )

      payload = Vapid::JWT.decode(token, test_key_pair)

      payload["aud"].as_s.should eq(test_audience)
      payload["sub"].as_s.should eq(test_subject)
      payload["exp"].should be_a(JSON::Any)
      payload["exp"].as_i64.should be > Time.utc.to_unix
    end

    it "sets expiration correctly" do
      expiration = 1.hour
      token = Vapid::JWT.encode(
        test_audience: test_audience,
        test_subject: test_subject,
        private_key: test_key_pair,
        expiration: expiration
      )

      payload = Vapid::JWT.decode(token, test_key_pair)
      exp_time = Time.unix(payload["exp"].as_i64)
      expected_time = Time.utc + expiration

      # Allow 5 second variance for test execution time
      (exp_time - expected_time).abs.should be < 5.seconds
    end

    it "includes extra claims when provided" do
      extra = {"custom" => "value", "count" => 42_i64}
      token = Vapid::JWT.encode(
        test_audience: test_audience,
        test_subject: test_subject,
        private_key: test_key_pair,
        extra_claims: extra
      )

      payload = Vapid::JWT.decode(token, test_key_pair)
      payload["custom"].as_s.should eq("value")
      payload["count"].as_i64.should eq(42)
    end

    it "uses default 12 hour expiration when not specified" do
      token = Vapid::JWT.encode(
        test_audience: test_audience,
        test_subject: test_subject,
        private_key: test_key_pair
      )

      payload = Vapid::JWT.decode(token, test_key_pair)
      exp_time = Time.unix(payload["exp"].as_i64)
      expected_time = Time.utc + 12.hours

      # Allow 5 second variance
      (exp_time - expected_time).abs.should be < 5.seconds
    end

    context "validation" do
      it "rejects empty test_audience" do
        expect_raises(Vapid::ValidationError, /Audience cannot be empty/) do
          Vapid::JWT.encode(
            test_audience: "",
            test_subject: test_subject,
            private_key: test_key_pair
          )
        end
      end

      it "rejects invalid test_audience URL" do
        expect_raises(Vapid::ValidationError, /must be a valid URL/) do
          Vapid::JWT.encode(
            test_audience: "not-a-url",
            test_subject: test_subject,
            private_key: test_key_pair
          )
        end
      end

      it "accepts http:// test_audience" do
        token = Vapid::JWT.encode(
          test_audience: "http://example.com",
          test_subject: test_subject,
          private_key: test_key_pair
        )
        token.should_not be_empty
      end

      it "accepts https:// test_audience" do
        token = Vapid::JWT.encode(
          test_audience: "https://example.com",
          test_subject: test_subject,
          private_key: test_key_pair
        )
        token.should_not be_empty
      end

      it "rejects empty test_subject" do
        expect_raises(Vapid::ValidationError, /Subject cannot be empty/) do
          Vapid::JWT.encode(
            test_audience: test_audience,
            test_subject: "",
            private_key: test_key_pair
          )
        end
      end

      it "rejects invalid test_subject format" do
        expect_raises(Vapid::ValidationError, /must be a mailto: or https: URL/) do
          Vapid::JWT.encode(
            test_audience: test_audience,
            test_subject: "invalid",
            private_key: test_key_pair
          )
        end
      end

      it "accepts mailto: test_subject" do
        token = Vapid::JWT.encode(
          test_audience: test_audience,
          test_subject: "mailto:test@example.com",
          private_key: test_key_pair
        )
        token.should_not be_empty
      end

      it "accepts https: test_subject" do
        token = Vapid::JWT.encode(
          test_audience: test_audience,
          test_subject: "https://example.com/contact",
          private_key: test_key_pair
        )
        token.should_not be_empty
      end

      it "rejects http: test_subject (only mailto and https allowed)" do
        expect_raises(Vapid::ValidationError, /must be a mailto: or https: URL/) do
          Vapid::JWT.encode(
            test_audience: test_audience,
            test_subject: "http://example.com",
            private_key: test_key_pair
          )
        end
      end

      it "rejects expiration over 24 hours" do
        expect_raises(Vapid::ValidationError, /cannot exceed 24 hours/) do
          Vapid::JWT.encode(
            test_audience: test_audience,
            test_subject: test_subject,
            private_key: test_key_pair,
            expiration: 25.hours
          )
        end
      end

      it "accepts expiration at exactly 24 hours" do
        token = Vapid::JWT.encode(
          test_audience: test_audience,
          test_subject: test_subject,
          private_key: test_key_pair,
          expiration: 24.hours
        )
        token.should_not be_empty
      end

      it "rejects negative expiration" do
        expect_raises(Vapid::ValidationError, /must be positive/) do
          Vapid::JWT.encode(
            test_audience: test_audience,
            test_subject: test_subject,
            private_key: test_key_pair,
            expiration: -1.hour
          )
        end
      end

      it "rejects zero expiration" do
        expect_raises(Vapid::ValidationError, /must be positive/) do
          Vapid::JWT.encode(
            test_audience: test_audience,
            test_subject: test_subject,
            private_key: test_key_pair,
            expiration: Time::Span.zero
          )
        end
      end
    end
  end

  describe ".decode" do
    it "decodes and verifies a valid token" do
      token = Vapid::JWT.encode(
        test_audience: test_audience,
        test_subject: test_subject,
        private_key: test_key_pair
      )

      payload = Vapid::JWT.decode(token, test_key_pair)
      payload.should be_a(Hash(String, JSON::Any))
    end

    it "raises JWTError for invalid signature" do
      wrong_key = Vapid::KeyPair.generate
      token = Vapid::JWT.encode(
        test_audience: test_audience,
        test_subject: test_subject,
        private_key: test_key_pair
      )

      expect_raises(Vapid::JWTError, /verification failed/) do
        Vapid::JWT.decode(token, wrong_key)
      end
    end

    it "raises JWTError for malformed token" do
      expect_raises(Vapid::JWTError, /Failed to decode/) do
        Vapid::JWT.decode("not.a.valid.jwt", test_key_pair)
      end
    end

    it "raises JWTError for token with only 2 segments" do
      expect_raises(Vapid::JWTError, /Failed to decode/) do
        Vapid::JWT.decode("header.payload", test_key_pair)
      end
    end

    it "raises JWTError for empty token" do
      expect_raises(Vapid::JWTError, /Failed to decode/) do
        Vapid::JWT.decode("", test_key_pair)
      end
    end

    it "correctly decodes all standard claims" do
      token = Vapid::JWT.encode(
        test_audience: test_audience,
        test_subject: test_subject,
        private_key: test_key_pair,
        expiration: 6.hours
      )

      payload = Vapid::JWT.decode(token, test_key_pair)

      payload["aud"].as_s.should eq(test_audience)
      payload["sub"].as_s.should eq(test_subject)
      payload["exp"].as_i64.should be_a(Int64)
    end
  end

  describe "edge cases" do
    it "handles very short expiration times" do
      token = Vapid::JWT.encode(
        test_audience: test_audience,
        test_subject: test_subject,
        private_key: test_key_pair,
        expiration: 1.second
      )

      payload = Vapid::JWT.decode(token, test_key_pair)
      exp_time = Time.unix(payload["exp"].as_i64)

      # Should be roughly 1 second from now
      (exp_time - Time.utc).total_seconds.should be_close(1.0, 2.0)
    end

    it "handles test_audience with port number" do
      token = Vapid::JWT.encode(
        test_audience: "https://example.com:8443",
        test_subject: test_subject,
        private_key: test_key_pair
      )

      payload = Vapid::JWT.decode(token, test_key_pair)
      payload["aud"].as_s.should eq("https://example.com:8443")
    end

    it "handles test_subject with special characters in email" do
      token = Vapid::JWT.encode(
        test_audience: test_audience,
        test_subject: "mailto:admin+test@example.com",
        private_key: test_key_pair
      )

      payload = Vapid::JWT.decode(token, test_key_pair)
      payload["sub"].as_s.should eq("mailto:admin+test@example.com")
    end

    it "handles test_subject with path in https URL" do
      token = Vapid::JWT.encode(
        test_audience: test_audience,
        test_subject: "https://example.com/contact/admin",
        private_key: test_key_pair
      )

      payload = Vapid::JWT.decode(token, test_key_pair)
      payload["sub"].as_s.should eq("https://example.com/contact/admin")
    end
  end
end
