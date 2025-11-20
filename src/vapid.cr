require "openssl"
require "jwt"
require "http/client"
require "json"
require "base64"

require "./vapid/version"
require "./vapid/errors"
require "./vapid/key_pair"
require "./vapid/jwt"
require "./vapid/request_headers"
require "./vapid/encryption"
require "./vapid/client"

# VAPID (Voluntary Application Server Identification) protocol implementation
# for Web Push authentication.
#
# This library provides:
# - ES256 cryptographic key pair generation and management
# - JWT token creation and signing for VAPID authentication
# - HTTP client for sending authenticated push notifications
#
# ## Usage
#
# ```
# # Generate a new key pair
# key_pair = Vapid::KeyPair.generate
#
# # Create VAPID headers for a push request
# headers = Vapid::RequestHeaders.new(
#   audience: "https://fcm.googleapis.com",
#   subject: "mailto:admin@example.com",
#   private_key: key_pair
# )
#
# # Send a push notification
# client = Vapid::Client.new
# client.send_notification(
#   endpoint: "https://fcm.googleapis.com/fcm/send/...",
#   headers: headers,
#   payload: {"title" => "Hello", "body" => "World"}.to_json
# )
# ```
module Vapid
end
