require "../spec_helper"

describe Vapid::Client do
  describe "#extract_audience" do
    it "extracts origin from endpoint URL" do
      client = Vapid::Client.new

      audience = client.extract_audience("https://fcm.googleapis.com/fcm/send/abc")

      audience.should eq("https://fcm.googleapis.com")
    end

    it "includes non-default port in audience" do
      client = Vapid::Client.new

      audience = client.extract_audience("https://example.com:8443/push")

      audience.should eq("https://example.com:8443")
    end

    it "excludes default HTTPS port (443)" do
      client = Vapid::Client.new

      audience = client.extract_audience("https://example.com:443/push")

      audience.should eq("https://example.com")
    end
  end

  describe "#send_notification" do
    it "sends notification with all required headers" do
      key_pair = test_key_pair
      endpoint = test_endpoint
      subject = test_subject

      # Generate test user keys for encryption
      user_key = Vapid::KeyPair.generate
      user_public_key = user_key.public_key_base64
      user_auth = Base64.urlsafe_encode(Random::Secure.random_bytes(16), padding: false)

      WebMock.stub(:post, endpoint).to_return(status: 201, body: "")

      client = Vapid::Client.new
      response = client.send_notification(
        endpoint: endpoint,
        subject: subject,
        private_key: key_pair,
        payload: {"title" => "Test"}.to_json,
        user_public_key: user_public_key,
        user_auth: user_auth
      )

      response.status_code.should eq(201)
    end

    it "includes custom TTL when specified" do
      key_pair = test_key_pair
      endpoint = test_endpoint
      subject = test_subject

      WebMock.stub(:post, endpoint)
        .with(headers: {"TTL" => "3600"})
        .to_return(status: 201)

      client = Vapid::Client.new
      client.send_notification(
        endpoint: endpoint,
        subject: subject,
        private_key: key_pair,
        ttl: 3600
      )
    end

    it "raises PushError for 401 Unauthorized" do
      key_pair = test_key_pair
      endpoint = test_endpoint
      subject = test_subject

      WebMock.stub(:post, endpoint).to_return(status: 401, body: "Unauthorized")

      client = Vapid::Client.new

      expect_raises(Vapid::PushError, /Push request failed with status 401/) do
        client.send_notification(
          endpoint: endpoint,
          subject: subject,
          private_key: key_pair
        )
      end
    end

    it "raises ValidationError for invalid endpoint URL" do
      key_pair = test_key_pair
      subject = test_subject

      client = Vapid::Client.new

      expect_raises(Vapid::ValidationError, /Invalid endpoint URL/) do
        client.send_notification(
          endpoint: "not-a-valid-url",
          subject: subject,
          private_key: key_pair
        )
      end
    end
  end
end
