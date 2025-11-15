require "../spec_helper"

describe Vapid::Client do
  
  
  

  describe "#extract_audience" do
    it "extracts origin from test_endpoint URL" do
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

    it "excludes default HTTP port (80)" do
      client = Vapid::Client.new

      audience = client.extract_audience("http://example.com:80/push")

      audience.should eq("http://example.com")
    end

    it "handles URLs with query parameters" do
      client = Vapid::Client.new

      audience = client.extract_audience("https://example.com/push?id=123")

      audience.should eq("https://example.com")
    end

    it "handles URLs with fragments" do
      client = Vapid::Client.new

      audience = client.extract_audience("https://example.com/push#section")

      audience.should eq("https://example.com")
    end
  end

  describe "#send_notification" do
    it "sends notification with all required headers" do
      WebMock.stub(:post, test_endpoint).to_return(status: 201, body: "")

      client = Vapid::Client.new
      response = client.send_notification(
        test_endpoint: test_endpoint,
        test_subject: test_subject,
        private_key: test_key_pair,
        payload: {"title" => "Test"}.to_json
      )

      response.status_code.should eq(201)
    end

    it "includes VAPID Authorization header" do
      WebMock.stub(:post, test_endpoint)
        .with(headers: {"Authorization" => /^vapid t=.+, k=.+$/})
        .to_return(status: 201)

      client = Vapid::Client.new
      client.send_notification(
        test_endpoint: test_endpoint,
        test_subject: test_subject,
        private_key: test_key_pair
      )
    end

    it "includes Crypto-Key header" do
      WebMock.stub(:post, test_endpoint)
        .with(headers: {"Crypto-Key" => /^p256ecdsa=.+$/})
        .to_return(status: 201)

      client = Vapid::Client.new
      client.send_notification(
        test_endpoint: test_endpoint,
        test_subject: test_subject,
        private_key: test_key_pair
      )
    end

    it "includes TTL header with default value" do
      WebMock.stub(:post, test_endpoint)
        .with(headers: {"TTL" => "2419200"})
        .to_return(status: 201)

      client = Vapid::Client.new
      client.send_notification(
        test_endpoint: test_endpoint,
        test_subject: test_subject,
        private_key: test_key_pair
      )
    end

    it "includes custom TTL when specified" do
      WebMock.stub(:post, test_endpoint)
        .with(headers: {"TTL" => "3600"})
        .to_return(status: 201)

      client = Vapid::Client.new
      client.send_notification(
        test_endpoint: test_endpoint,
        test_subject: test_subject,
        private_key: test_key_pair,
        ttl: 3600
      )
    end

    it "includes Urgency header with default value" do
      WebMock.stub(:post, test_endpoint)
        .with(headers: {"Urgency" => "normal"})
        .to_return(status: 201)

      client = Vapid::Client.new
      client.send_notification(
        test_endpoint: test_endpoint,
        test_subject: test_subject,
        private_key: test_key_pair
      )
    end

    it "includes custom urgency when specified" do
      WebMock.stub(:post, test_endpoint)
        .with(headers: {"Urgency" => "high"})
        .to_return(status: 201)

      client = Vapid::Client.new
      client.send_notification(
        test_endpoint: test_endpoint,
        test_subject: test_subject,
        private_key: test_key_pair,
        urgency: "high"
      )
    end

    it "includes Topic header when specified" do
      WebMock.stub(:post, test_endpoint)
        .with(headers: {"Topic" => "updates"})
        .to_return(status: 201)

      client = Vapid::Client.new
      client.send_notification(
        test_endpoint: test_endpoint,
        test_subject: test_subject,
        private_key: test_key_pair,
        topic: "updates"
      )
    end

    it "includes payload in request body" do
      payload = {"title" => "Test", "body" => "Message"}.to_json

      WebMock.stub(:post, test_endpoint)
        .with(body: payload)
        .to_return(status: 201)

      client = Vapid::Client.new
      client.send_notification(
        test_endpoint: test_endpoint,
        test_subject: test_subject,
        private_key: test_key_pair,
        payload: payload
      )
    end

    it "includes Content-Type header when payload present" do
      WebMock.stub(:post, test_endpoint)
        .with(headers: {"Content-Type" => "application/octet-stream"})
        .to_return(status: 201)

      client = Vapid::Client.new
      client.send_notification(
        test_endpoint: test_endpoint,
        test_subject: test_subject,
        private_key: test_key_pair,
        payload: {"test" => "data"}.to_json
      )
    end

    it "includes Content-Encoding header when payload present" do
      WebMock.stub(:post, test_endpoint)
        .with(headers: {"Content-Encoding" => "aes128gcm"})
        .to_return(status: 201)

      client = Vapid::Client.new
      client.send_notification(
        test_endpoint: test_endpoint,
        test_subject: test_subject,
        private_key: test_key_pair,
        payload: {"test" => "data"}.to_json
      )
    end

    it "sets Content-Length to 0 when no payload" do
      WebMock.stub(:post, test_endpoint)
        .with(headers: {"Content-Length" => "0"})
        .to_return(status: 201)

      client = Vapid::Client.new
      client.send_notification(
        test_endpoint: test_endpoint,
        test_subject: test_subject,
        private_key: test_key_pair
      )
    end

    it "uses custom audience when provided" do
      custom_audience = "https://custom.push.service"
      WebMock.stub(:post, test_endpoint).to_return(status: 201)

      client = Vapid::Client.new
      client.send_notification(
        test_endpoint: test_endpoint,
        audience: custom_audience,
        test_subject: test_subject,
        private_key: test_key_pair
      )

      # Verify by decoding the JWT from the request
      # In a real scenario, we'd intercept the request
      # For now, just ensure it doesn't raise an error
    end

    it "extracts audience from test_endpoint when not provided" do
      WebMock.stub(:post, test_endpoint).to_return(status: 201)

      client = Vapid::Client.new
      response = client.send_notification(
        test_endpoint: test_endpoint,
        test_subject: test_subject,
        private_key: test_key_pair
      )

      response.status_code.should eq(201)
    end

    it "accepts pre-built RequestHeaders" do
      headers = Vapid::RequestHeaders.new(
        audience: "https://fcm.googleapis.com",
        test_subject: test_subject,
        private_key: test_key_pair
      )

      WebMock.stub(:post, test_endpoint).to_return(status: 201)

      client = Vapid::Client.new
      response = client.send_notification(
        test_endpoint: test_endpoint,
        headers: headers
      )

      response.status_code.should eq(201)
    end

    context "error handling" do
      it "raises PushError for 400 Bad Request" do
        WebMock.stub(:post, test_endpoint).to_return(status: 400, body: "Bad Request")

        client = Vapid::Client.new

        expect_raises(Vapid::PushError, /Push request failed with status 400/) do
          client.send_notification(
            test_endpoint: test_endpoint,
            test_subject: test_subject,
            private_key: test_key_pair
          )
        end
      end

      it "raises PushError for 401 Unauthorized" do
        WebMock.stub(:post, test_endpoint).to_return(status: 401, body: "Unauthorized")

        client = Vapid::Client.new

        expect_raises(Vapid::PushError, /Push request failed with status 401/) do
          client.send_notification(
            test_endpoint: test_endpoint,
            test_subject: test_subject,
            private_key: test_key_pair
          )
        end
      end

      it "raises PushError for 404 Not Found" do
        WebMock.stub(:post, test_endpoint).to_return(status: 404, body: "Not Found")

        client = Vapid::Client.new

        expect_raises(Vapid::PushError, /Push request failed with status 404/) do
          client.send_notification(
            test_endpoint: test_endpoint,
            test_subject: test_subject,
            private_key: test_key_pair
          )
        end
      end

      it "raises PushError for 410 Gone (expired subscription)" do
        WebMock.stub(:post, test_endpoint).to_return(status: 410, body: "Gone")

        client = Vapid::Client.new

        expect_raises(Vapid::PushError, /Push request failed with status 410/) do
          client.send_notification(
            test_endpoint: test_endpoint,
            test_subject: test_subject,
            private_key: test_key_pair
          )
        end
      end

      it "raises PushError for 500 Server Error" do
        WebMock.stub(:post, test_endpoint).to_return(status: 500, body: "Server Error")

        client = Vapid::Client.new

        expect_raises(Vapid::PushError, /Push request failed with status 500/) do
          client.send_notification(
            test_endpoint: test_endpoint,
            test_subject: test_subject,
            private_key: test_key_pair
          )
        end
      end

      it "includes status code in PushError" do
        WebMock.stub(:post, test_endpoint).to_return(status: 400, body: "Bad Request")

        client = Vapid::Client.new

        begin
          client.send_notification(
            test_endpoint: test_endpoint,
            test_subject: test_subject,
            private_key: test_key_pair
          )
          fail "Expected PushError to be raised"
        rescue ex : Vapid::PushError
          ex.status_code.should eq(400)
        end
      end

      it "includes response body in PushError" do
        WebMock.stub(:post, test_endpoint).to_return(status: 400, body: "Invalid request")

        client = Vapid::Client.new

        begin
          client.send_notification(
            test_endpoint: test_endpoint,
            test_subject: test_subject,
            private_key: test_key_pair
          )
          fail "Expected PushError to be raised"
        rescue ex : Vapid::PushError
          ex.response_body.should eq("Invalid request")
        end
      end

      it "raises ValidationError for invalid test_endpoint URL" do
        client = Vapid::Client.new

        expect_raises(Vapid::ValidationError, /Invalid test_endpoint URL/) do
          client.send_notification(
            test_endpoint: "not-a-valid-url",
            test_subject: test_subject,
            private_key: test_key_pair
          )
        end
      end

      it "raises ValidationError for invalid urgency" do
        WebMock.stub(:post, test_endpoint).to_return(status: 201)

        client = Vapid::Client.new

        expect_raises(Vapid::ValidationError, /Invalid urgency/) do
          client.send_notification(
            test_endpoint: test_endpoint,
            test_subject: test_subject,
            private_key: test_key_pair,
            urgency: "invalid"
          )
        end
      end

      it "raises ValidationError when neither headers nor credentials provided" do
        client = Vapid::Client.new

        expect_raises(Vapid::ValidationError, /Must provide either headers or/) do
          client.send_notification(
            test_endpoint: test_endpoint
          )
        end
      end
    end

    context "valid urgency levels" do
      it "accepts 'very-low' urgency" do
        WebMock.stub(:post, test_endpoint).to_return(status: 201)

        client = Vapid::Client.new
        response = client.send_notification(
          test_endpoint: test_endpoint,
          test_subject: test_subject,
          private_key: test_key_pair,
          urgency: "very-low"
        )

        response.status_code.should eq(201)
      end

      it "accepts 'low' urgency" do
        WebMock.stub(:post, test_endpoint).to_return(status: 201)

        client = Vapid::Client.new
        response = client.send_notification(
          test_endpoint: test_endpoint,
          test_subject: test_subject,
          private_key: test_key_pair,
          urgency: "low"
        )

        response.status_code.should eq(201)
      end

      it "accepts 'normal' urgency" do
        WebMock.stub(:post, test_endpoint).to_return(status: 201)

        client = Vapid::Client.new
        response = client.send_notification(
          test_endpoint: test_endpoint,
          test_subject: test_subject,
          private_key: test_key_pair,
          urgency: "normal"
        )

        response.status_code.should eq(201)
      end

      it "accepts 'high' urgency" do
        WebMock.stub(:post, test_endpoint).to_return(status: 201)

        client = Vapid::Client.new
        response = client.send_notification(
          test_endpoint: test_endpoint,
          test_subject: test_subject,
          private_key: test_key_pair,
          urgency: "high"
        )

        response.status_code.should eq(201)
      end
    end

    context "edge cases" do
      it "handles test_endpoint with non-standard port" do
        custom_endpoint = "https://example.com:8443/push/abc123"
        WebMock.stub(:post, custom_endpoint).to_return(status: 201)

        client = Vapid::Client.new
        response = client.send_notification(
          test_endpoint: custom_endpoint,
          test_subject: test_subject,
          private_key: test_key_pair
        )

        response.status_code.should eq(201)
      end

      it "handles empty payload (trigger notification)" do
        WebMock.stub(:post, test_endpoint).to_return(status: 201)

        client = Vapid::Client.new
        response = client.send_notification(
          test_endpoint: test_endpoint,
          test_subject: test_subject,
          private_key: test_key_pair,
          payload: nil
        )

        response.status_code.should eq(201)
      end

      it "handles very small TTL" do
        WebMock.stub(:post, test_endpoint).to_return(status: 201)

        client = Vapid::Client.new
        response = client.send_notification(
          test_endpoint: test_endpoint,
          test_subject: test_subject,
          private_key: test_key_pair,
          ttl: 0
        )

        response.status_code.should eq(201)
      end

      it "handles very large TTL" do
        WebMock.stub(:post, test_endpoint).to_return(status: 201)

        client = Vapid::Client.new
        response = client.send_notification(
          test_endpoint: test_endpoint,
          test_subject: test_subject,
          private_key: test_key_pair,
          ttl: 2_592_000 # 30 days
        )

        response.status_code.should eq(201)
      end
    end
  end
end
