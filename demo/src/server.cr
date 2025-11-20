require "kemal"
require "json"
require "vapid"
require "./database"

module VapidDemo
  class Server
    VAPID_KEYS_PATH = "db/vapid_keys.pem"

    # Initialize VAPID keys
    def self.init_vapid_keys
      if File.exists?(VAPID_KEYS_PATH)
        puts "✓ Loading existing VAPID keys from #{VAPID_KEYS_PATH}"
        Vapid::KeyPair.from_pem(File.read(VAPID_KEYS_PATH))
      else
        puts "✓ Generating new VAPID keys..."
        key_pair = Vapid::KeyPair.generate
        File.write(VAPID_KEYS_PATH, key_pair.private_key_pem)
        puts "✓ VAPID keys saved to #{VAPID_KEYS_PATH}"
        key_pair
      end
    end

    def self.start
      # Initialize database
      Database.setup

      # Initialize VAPID keys
      vapid_keys = init_vapid_keys
      public_key = vapid_keys.public_key_base64

      puts "="*60
      puts "VAPID Public Key (for frontend):"
      puts public_key
      puts "="*60

      # Serve static files from public directory
      serve_static({"gzip" => true, "dir_listing" => false})

      # CORS headers for development
      before_all do |env|
        env.response.headers["Access-Control-Allow-Origin"] = "*"
        env.response.headers["Access-Control-Allow-Methods"] = "GET, POST, DELETE, OPTIONS"
        env.response.headers["Access-Control-Allow-Headers"] = "Content-Type"
      end

      # Handle OPTIONS requests for CORS
      options "/*" do |env|
        env.response.status_code = 204
      end

      # Get public VAPID key
      get "/api/vapid-public-key" do |env|
        env.response.content_type = "application/json"
        {public_key: public_key}.to_json
      end

      # Subscribe to push notifications
      post "/api/subscribe" do |env|
        env.response.content_type = "application/json"

        begin
          body = JSON.parse(env.request.body.not_nil!)
          user_id = body["user_id"].as_s
          subscription = body["subscription"].as_h

          endpoint = subscription["endpoint"].as_s
          keys = subscription["keys"].as_h
          p256dh = keys["p256dh"].as_s
          auth = keys["auth"].as_s

          # Save subscription to database
          sub = Subscription.create(user_id, endpoint, p256dh, auth)

          {
            success:         true,
            message:         "Subscription saved successfully",
            subscription_id: sub.id,
          }.to_json
        rescue ex
          env.response.status_code = 400
          {success: false, error: ex.message}.to_json
        end
      end

      # Unsubscribe from push notifications
      delete "/api/subscribe" do |env|
        env.response.content_type = "application/json"

        begin
          body = JSON.parse(env.request.body.not_nil!)
          endpoint = body["endpoint"].as_s

          deleted = Subscription.delete(endpoint)

          {
            success: deleted,
            message: deleted ? "Subscription removed" : "Subscription not found",
          }.to_json
        rescue ex
          env.response.status_code = 400
          {success: false, error: ex.message}.to_json
        end
      end

      # Get all subscriptions (for admin)
      get "/api/subscriptions" do |env|
        env.response.content_type = "application/json"

        subscriptions = Subscription.all.map do |sub|
          {
            id:         sub.id,
            user_id:    sub.user_id,
            endpoint:   sub.endpoint,
            created_at: sub.created_at,
          }
        end

        {
          success:       true,
          count:         subscriptions.size,
          subscriptions: subscriptions,
        }.to_json
      end

      # Send notification to specific user
      post "/api/send-notification" do |env|
        env.response.content_type = "application/json"

        begin
          body = JSON.parse(env.request.body.not_nil!)
          user_id = body["user_id"]?.try(&.as_s)
          title = body["title"].as_s
          message = body["message"].as_s
          url = body["url"]?.try(&.as_s) || "/"
          icon = body["icon"]?.try(&.as_s) || "/icon.png"

          # Get subscriptions for user(s)
          subscriptions = if user_id
                            Subscription.find_by_user_id(user_id)
                          else
                            Subscription.all
                          end

          if subscriptions.empty?
            env.response.status_code = 404
            next {success: false, error: "No subscriptions found"}.to_json
          end

          # Create notification payload
          payload = {
            notification: {
              title: title,
              body:  message,
              icon:  icon,
              data:  {
                url: url,
              },
            },
          }.to_json

          # Send to all user's subscriptions
          client = Vapid::Client.new
          results = [] of Hash(String, String | Int32 | Bool | Nil)
          failed = 0
          succeeded = 0

          subscriptions.each do |sub|
            begin
              response = client.send_notification(
                endpoint: sub.endpoint,
                subject: "mailto:admin@example.com",
                private_key: vapid_keys,
                payload: payload,
                user_public_key: sub.p256dh_key,
                user_auth: sub.auth_key,
                ttl: 86400,
                urgency: "normal"
              )

              succeeded += 1
              results << {
                "endpoint" => sub.endpoint,
                "status"   => response.status_code,
                "success"  => true,
                "error"    => nil,
              }
            rescue ex : Vapid::PushError
              failed += 1
              results << {
                "endpoint" => sub.endpoint,
                "status"   => ex.status_code || 0,
                "error"    => ex.message,
                "success"  => false,
              }

              # Remove expired/invalid subscriptions
              if ex.status_code == 404 || ex.status_code == 410
                Subscription.delete(sub.endpoint)
              end
            rescue ex
              failed += 1
              results << {
                "endpoint" => sub.endpoint,
                "status"   => 0,
                "error"    => ex.message,
                "success"  => false,
              }
            end
          end

          {
            success:   succeeded > 0,
            total:     subscriptions.size,
            succeeded: succeeded,
            failed:    failed,
            results:   results,
          }.to_json
        rescue ex
          env.response.status_code = 400
          {success: false, error: ex.message}.to_json
        end
      end

      # Test notification endpoint
      post "/api/test-notification" do |env|
        env.response.content_type = "application/json"

        begin
          body = JSON.parse(env.request.body.not_nil!)
          user_id = body["user_id"].as_s

          # Get user's subscriptions
          subscriptions = Subscription.find_by_user_id(user_id)

          if subscriptions.empty?
            env.response.status_code = 404
            next {success: false, error: "No subscriptions found for user"}.to_json
          end

          # Send test notification
          payload = {
            notification: {
              title: "Test Notification",
              body:  "If you see this, push notifications are working! 🎉",
              icon:  "/icon.png",
              badge: "/badge.png",
              data:  {
                url:  "/",
                test: true,
              },
            },
          }.to_json

          client = Vapid::Client.new
          succeeded = 0
          failed = 0

          subscriptions.each do |sub|
            begin
              client.send_notification(
                endpoint: sub.endpoint,
                subject: "mailto:admin@example.com",
                private_key: vapid_keys,
                payload: payload,
                user_public_key: sub.p256dh_key,
                user_auth: sub.auth_key,
                ttl: 3600
              )
              succeeded += 1
            rescue ex : Vapid::PushError
              failed += 1
              # Remove expired subscriptions
              if ex.status_code == 404 || ex.status_code == 410
                Subscription.delete(sub.endpoint)
              end
            rescue
              failed += 1
            end
          end

          {
            success: succeeded > 0,
            sent:    succeeded,
            failed:  failed,
          }.to_json
        rescue ex
          env.response.status_code = 400
          {success: false, error: ex.message}.to_json
        end
      end

      # Health check
      get "/api/health" do
        {
          status:        "ok",
          subscriptions: Subscription.count,
        }.to_json
      end

      puts "\n" + "="*60
      puts "🚀 VAPID Demo Server Starting..."
      puts "="*60
      puts "📍 Local: http://localhost:3000"
      puts "📍 Admin: http://localhost:3000/admin.html"
      # Temporarily commented out to debug segfault
      # puts "📊 Total Subscriptions: #{Subscription.count}"
      puts "="*60
      puts "\n💡 To use with ngrok:"
      puts "   ngrok http 3000"
      puts "="*60 + "\n"

      Kemal.run
    end
  end
end

# Start the server
VapidDemo::Server.start
