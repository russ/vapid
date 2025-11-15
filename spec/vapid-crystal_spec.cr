require "./spec_helper"

describe Vapid do
  it "has a version number" do
    Vapid::VERSION.should_not be_nil
    Vapid::VERSION.should be_a(String)
  end

  it "can generate key pairs" do
    key_pair = Vapid::KeyPair.generate
    key_pair.should be_a(Vapid::KeyPair)
  end

  it "can encode JWT tokens" do
    key_pair = Vapid::KeyPair.generate
    token = Vapid::JWT.encode(
      audience: "https://example.com",
      subject: "mailto:test@example.com",
      private_key: key_pair
    )
    token.should be_a(String)
  end

  it "can create request headers" do
    key_pair = Vapid::KeyPair.generate
    headers = Vapid::RequestHeaders.new(
      audience: "https://example.com",
      subject: "mailto:test@example.com",
      private_key: key_pair
    )
    headers.should be_a(Vapid::RequestHeaders)
  end

  it "can create a client" do
    client = Vapid::Client.new
    client.should be_a(Vapid::Client)
  end
end
