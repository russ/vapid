require "spec"
require "webmock"
require "../src/vapid"

# Enable WebMock for HTTP testing
WebMock.stub(:post, /./)

Spec.before_each do
  WebMock.reset
end

# Helper methods for specs
def test_key_pair
  Vapid::KeyPair.generate
end

def test_audience
  "https://fcm.googleapis.com"
end

def test_subject
  "mailto:admin@example.com"
end

def test_endpoint
  "https://fcm.googleapis.com/fcm/send/subscription123"
end
