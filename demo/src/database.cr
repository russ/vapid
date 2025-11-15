require "sqlite3"

module VapidDemo
  class Database
    DB_PATH = "db/vapid_demo.db"

    def self.setup
      db = DB.open("sqlite3://#{DB_PATH}")

      # Create subscriptions table
      db.exec <<-SQL
        CREATE TABLE IF NOT EXISTS subscriptions (
          id INTEGER PRIMARY KEY AUTOINCREMENT,
          user_id TEXT NOT NULL,
          endpoint TEXT NOT NULL UNIQUE,
          p256dh_key TEXT NOT NULL,
          auth_key TEXT NOT NULL,
          created_at TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP,
          updated_at TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP
        )
      SQL

      # Create index on user_id for faster lookups
      db.exec <<-SQL
        CREATE INDEX IF NOT EXISTS idx_subscriptions_user_id
        ON subscriptions(user_id)
      SQL

      db.close
      puts "✓ Database initialized at #{DB_PATH}"
    end

    def self.connection
      DB.open("sqlite3://#{DB_PATH}")
    end
  end

  class Subscription
    property id : Int64?
    property user_id : String
    property endpoint : String
    property p256dh_key : String
    property auth_key : String
    property created_at : String?
    property updated_at : String?

    def initialize(
      @user_id : String,
      @endpoint : String,
      @p256dh_key : String,
      @auth_key : String,
      @id : Int64? = nil,
      @created_at : String? = nil,
      @updated_at : String? = nil
    )
    end

    def self.create(user_id : String, endpoint : String, p256dh_key : String, auth_key : String) : Subscription
      db = Database.connection

      begin
        # Try to update existing subscription first
        db.exec(
          "UPDATE subscriptions SET p256dh_key = ?, auth_key = ?, updated_at = CURRENT_TIMESTAMP WHERE endpoint = ?",
          p256dh_key, auth_key, endpoint
        )

        # If no rows were updated, insert new subscription
        if db.exec("SELECT changes()").scalar.as(Int64) == 0
          db.exec(
            "INSERT INTO subscriptions (user_id, endpoint, p256dh_key, auth_key) VALUES (?, ?, ?, ?)",
            user_id, endpoint, p256dh_key, auth_key
          )
        end

        # Fetch the created/updated subscription
        find_by_endpoint(endpoint).not_nil!
      ensure
        db.close
      end
    end

    def self.find_by_endpoint(endpoint : String) : Subscription?
      db = Database.connection

      begin
        db.query_one?(
          "SELECT id, user_id, endpoint, p256dh_key, auth_key, created_at, updated_at FROM subscriptions WHERE endpoint = ?",
          endpoint
        ) do |rs|
          Subscription.new(
            user_id: rs.read(String),
            endpoint: rs.read(String),
            p256dh_key: rs.read(String),
            auth_key: rs.read(String),
            id: rs.read(Int64),
            created_at: rs.read(String),
            updated_at: rs.read(String)
          )
        end
      ensure
        db.close
      end
    end

    def self.find_by_user_id(user_id : String) : Array(Subscription)
      db = Database.connection
      subscriptions = [] of Subscription

      begin
        db.query(
          "SELECT id, user_id, endpoint, p256dh_key, auth_key, created_at, updated_at FROM subscriptions WHERE user_id = ?",
          user_id
        ) do |rs|
          rs.each do
            subscriptions << Subscription.new(
              user_id: rs.read(String),
              endpoint: rs.read(String),
              p256dh_key: rs.read(String),
              auth_key: rs.read(String),
              id: rs.read(Int64),
              created_at: rs.read(String),
              updated_at: rs.read(String)
            )
          end
        end
      ensure
        db.close
      end

      subscriptions
    end

    def self.all : Array(Subscription)
      db = Database.connection
      subscriptions = [] of Subscription

      begin
        db.query(
          "SELECT id, user_id, endpoint, p256dh_key, auth_key, created_at, updated_at FROM subscriptions ORDER BY created_at DESC"
        ) do |rs|
          rs.each do
            subscriptions << Subscription.new(
              user_id: rs.read(String),
              endpoint: rs.read(String),
              p256dh_key: rs.read(String),
              auth_key: rs.read(String),
              id: rs.read(Int64),
              created_at: rs.read(String),
              updated_at: rs.read(String)
            )
          end
        end
      ensure
        db.close
      end

      subscriptions
    end

    def self.delete(endpoint : String) : Bool
      db = Database.connection

      begin
        db.exec("DELETE FROM subscriptions WHERE endpoint = ?", endpoint)
        db.exec("SELECT changes()").scalar.as(Int64) > 0
      ensure
        db.close
      end
    end

    def self.count : Int64
      db = Database.connection

      begin
        db.scalar("SELECT COUNT(*) FROM subscriptions").as(Int64)
      ensure
        db.close
      end
    end
  end
end
