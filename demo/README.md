# VAPID Push Notifications Demo

A complete, production-ready demo application showcasing web push notifications using VAPID authentication, built with Crystal, Kemal, and SQLite.

## Features

- 🔔 **Real-time Push Notifications** - Send notifications to subscribed users
- 🔐 **VAPID Authentication** - Secure ES256-based authentication
- 💾 **SQLite Database** - Persistent subscription management
- 🎨 **Modern UI** - Beautiful, responsive interfaces
- 👥 **User Targeting** - Send to specific users or broadcast to all
- 🧪 **Test Notifications** - Easy testing functionality
- 🎛️ **Admin Dashboard** - Manage and send notifications
- 🌐 **ngrok Ready** - Works seamlessly with ngrok for HTTPS testing
- 🐳 **Docker Support** - One-command deployment with Docker Compose

## Quick Start

### Option 1: Docker (Recommended)

**Fastest way to get started!**

```bash
# Navigate to demo directory
cd demo

# Set up your ngrok auth token (required for HTTPS)
# Get your free token at: https://dashboard.ngrok.com/get-started/your-authtoken
export NGROK_AUTHTOKEN=your_token_here

# Or create a .env file:
cp .env.example .env
# Then edit .env and add your token

# Start with docker compose
docker-compose up -d
```

That's it!

👉 **See [DOCKER.md](DOCKER.md) for complete Docker documentation**

**Note**: The ngrok auth token is required because iOS push notifications need HTTPS. Sign up for free at [ngrok.com](https://ngrok.com).

### Option 2: Native Crystal

### Prerequisites

- Crystal 1.16.3 or higher
- SQLite 3
- Modern web browser with push notification support
- ngrok (optional, for HTTPS testing)

### Installation

1. **Navigate to the demo directory:**
   ```bash
   cd demo
   ```

2. **Install dependencies:**
   ```bash
   shards install
   ```

3. **Initialize the database:**
   The database will be created automatically on first run.

4. **Start the server:**
   ```bash
   crystal src/server.cr
   ```

   The server will start on `http://localhost:3000`

### Using with ngrok (Recommended for Testing)

Push notifications require HTTPS in production. Use ngrok for local testing:

1. **Start the demo server:**
   ```bash
   crystal src/server.cr
   ```

2. **In another terminal, start ngrok:**
   ```bash
   ngrok http 3000
   ```

3. **Access your app:**
   - Open the HTTPS URL provided by ngrok (e.g., `https://abc123.ngrok.io`)
   - ngrok provides a valid HTTPS certificate required for push notifications

## Usage Guide

### For End Users

1. **Open the demo page** at `/index.html`

2. **Enter a User ID** (e.g., `user123`)
   - This can be any identifier (username, email, UUID, etc.)

3. **Click "Enable Push Notifications"**
   - Browser will request permission
   - Grant permission to receive notifications

4. **Test your subscription**
   - Click "Send Test Notification"
   - You should receive a test notification

### For Administrators

1. **Open the admin dashboard** at `/admin.html`

2. **View active subscriptions**
   - See all users subscribed to notifications
   - View subscription details and timestamps

3. **Send notifications:**

   **To a specific user:**
   - Enter their User ID in "Target User"
   - Fill in title and message
   - Click "Send Notification"

   **To all users:**
   - Leave "Target User" empty
   - Fill in title and message
   - Click "Send Notification"

## API Documentation

### Base URL
```
http://localhost:3000/api
```

### Endpoints

#### Get VAPID Public Key
```http
GET /api/vapid-public-key
```

**Response:**
```json
{
  "public_key": "BKj3vCS4mC3pP6..."
}
```

#### Subscribe to Notifications
```http
POST /api/subscribe
```

**Request:**
```json
{
  "user_id": "user123",
  "subscription": {
    "endpoint": "https://fcm.googleapis.com/fcm/send/...",
    "keys": {
      "p256dh": "...",
      "auth": "..."
    }
  }
}
```

**Response:**
```json
{
  "success": true,
  "message": "Subscription saved successfully",
  "subscription_id": 1
}
```

#### Unsubscribe
```http
DELETE /api/subscribe
```

**Request:**
```json
{
  "endpoint": "https://fcm.googleapis.com/fcm/send/..."
}
```

#### Get All Subscriptions
```http
GET /api/subscriptions
```

**Response:**
```json
{
  "success": true,
  "count": 5,
  "subscriptions": [
    {
      "id": 1,
      "user_id": "user123",
      "endpoint": "https://...",
      "created_at": "2024-01-15T10:30:00Z"
    }
  ]
}
```

#### Send Notification
```http
POST /api/send-notification
```

**Request:**
```json
{
  "user_id": "user123",  // Optional - omit to send to all
  "title": "Hello!",
  "message": "This is a push notification",
  "url": "/dashboard",   // Optional - click destination
  "icon": "/icon.png"    // Optional - notification icon
}
```

**Response:**
```json
{
  "success": true,
  "total": 3,
  "succeeded": 3,
  "failed": 0,
  "results": [...]
}
```

#### Send Test Notification
```http
POST /api/test-notification
```

**Request:**
```json
{
  "user_id": "user123"
}
```

#### Health Check
```http
GET /api/health
```

**Response:**
```json
{
  "status": "ok",
  "subscriptions": 10
}
```

## Project Structure

```
demo/
├── shard.yml              # Dependencies
├── README.md              # This file
├── src/
│   ├── server.cr          # Main Kemal server
│   └── database.cr        # Database models
├── public/                # Static files
│   ├── index.html         # User interface
│   ├── app.js             # Frontend JavaScript
│   ├── admin.html         # Admin dashboard
│   ├── admin.js           # Admin JavaScript
│   ├── service-worker.js  # Push notification handler
│   ├── icon.png           # Notification icon
│   └── badge.png          # Notification badge
└── db/
    ├── vapid_demo.db      # SQLite database (created on first run)
    └── vapid_keys.pem     # VAPID private key (generated on first run)
```

## Database Schema

### subscriptions table

| Column      | Type    | Description                          |
|-------------|---------|--------------------------------------|
| id          | INTEGER | Primary key                          |
| user_id     | TEXT    | User identifier                      |
| endpoint    | TEXT    | Push service endpoint (unique)       |
| p256dh_key  | TEXT    | Client public key                    |
| auth_key    | TEXT    | Client authentication secret         |
| created_at  | TEXT    | Timestamp of subscription creation   |
| updated_at  | TEXT    | Timestamp of last update             |

## Configuration

### Environment Variables

Currently, the demo uses default configuration. You can modify these in `src/server.cr`:

- **Port**: 3000 (default Kemal port)
- **Database Path**: `db/vapid_demo.db`
- **VAPID Keys Path**: `db/vapid_keys.pem`
- **Subject**: `mailto:admin@vapid-demo.local`

### Customizing Notifications

Edit notification appearance in `public/service-worker.js`:

```javascript
const options = {
    body: data.body,
    icon: data.icon,
    badge: data.badge,
    vibrate: [200, 100, 200],  // Customize vibration pattern
    tag: 'vapid-demo',          // Notification grouping
    requireInteraction: false   // Auto-dismiss
};
```

## Production Deployment

### Security Considerations

1. **HTTPS Required**: Push notifications only work over HTTPS
2. **Secure Keys**: Store VAPID private keys securely (environment variables, secrets manager)
3. **Input Validation**: Validate all user inputs
4. **Rate Limiting**: Implement rate limiting for API endpoints
5. **CORS**: Configure proper CORS settings for production

### Deployment Checklist

- [ ] Use environment variables for sensitive data
- [ ] Enable HTTPS (Let's Encrypt, Cloudflare, etc.)
- [ ] Configure proper CORS settings
- [ ] Set up database backups
- [ ] Implement logging and monitoring
- [ ] Add rate limiting
- [ ] Use a reverse proxy (nginx, Caddy)
- [ ] Handle subscription cleanup (remove expired/invalid subscriptions)

### Example Production Configuration

```crystal
# Use environment variables
ENV["VAPID_SUBJECT"] ||= "mailto:admin@example.com"
ENV["DATABASE_PATH"] ||= "/var/lib/vapid/subscriptions.db"
ENV["VAPID_KEYS_PATH"] ||= "/etc/vapid/keys.pem"
```

## Troubleshooting

### Push notifications not working

1. **Check HTTPS**: Ensure you're using HTTPS (use ngrok for testing)
2. **Browser support**: Check if your browser supports push notifications
3. **Permissions**: Verify notification permissions are granted
4. **Service worker**: Open browser DevTools → Application → Service Workers
5. **Console logs**: Check browser console for errors

### Subscription fails

- **VAPID key mismatch**: Ensure the public key matches the private key
- **Invalid endpoint**: Check that the push service endpoint is valid
- **Network issues**: Verify server is accessible

### No notifications received

- **Check subscription**: Verify subscription exists in database
- **TTL expired**: Check notification TTL hasn't expired
- **Browser closed**: Some browsers require the browser to be open
- **Do Not Disturb**: Check device notification settings

### Database errors

```bash
# Reset database
rm db/vapid_demo.db
# Restart server to recreate
crystal src/server.cr
```

## Development

### Running in development mode

```bash
# Watch for changes and auto-reload
crystal run src/server.cr

# With verbose logging
KEMAL_ENV=development crystal src/server.cr
```

### Running tests

```bash
# Run database tests
crystal spec
```

### Code formatting

```bash
crystal tool format
```

## Browser Compatibility

| Browser | Version | Support |
|---------|---------|---------|
| Chrome  | 50+     | ✅ Full  |
| Firefox | 44+     | ✅ Full  |
| Safari  | 16+     | ✅ Full  |
| Edge    | 17+     | ✅ Full  |
| Opera   | 37+     | ✅ Full  |

## Performance

- **Subscription storage**: O(1) for endpoint lookups
- **User targeting**: Indexed by user_id for fast queries
- **Concurrent sending**: Uses Crystal's fiber-based concurrency
- **Database**: SQLite handles thousands of subscriptions efficiently

## Examples

### Send notification to specific user

```bash
curl -X POST http://localhost:3000/api/send-notification \
  -H "Content-Type: application/json" \
  -d '{
    "user_id": "user123",
    "title": "Welcome!",
    "message": "Thanks for subscribing",
    "url": "/dashboard"
  }'
```

### Broadcast to all users

```bash
curl -X POST http://localhost:3000/api/send-notification \
  -H "Content-Type: application/json" \
  -d '{
    "title": "System Announcement",
    "message": "Scheduled maintenance tonight at 10 PM"
  }'
```

### Get subscription count

```bash
curl http://localhost:3000/api/health
```

## License

MIT License - Same as the main VAPID library

## Support

For issues and questions:
- Check the main [VAPID library README](../README.md)
- Review [VAPID RFC 8292](https://tools.ietf.org/html/rfc8292)
- Check browser console for client-side errors
- Review server logs for backend issues

## Contributing

Contributions are welcome! Please ensure:
- Code is formatted with `crystal tool format`
- All tests pass
- Documentation is updated
- Examples are provided for new features

---

**Built with Crystal 💎 and VAPID 🔔**
