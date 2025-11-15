# Quick Start Guide - VAPID Demo

Get up and running with the VAPID push notifications demo in 5 minutes!

## Prerequisites

**Option 1 - Docker (Easiest):**
- Docker and Docker Compose installed
- Modern web browser

**Option 2 - Native:**
- Crystal 1.16.3+ installed
- Modern web browser (Chrome, Firefox, Safari 16+, or Edge)
- ngrok (optional but recommended for HTTPS)

## Quick Start with Docker (Recommended)

### 1. Start Everything

```bash
cd demo
./docker-run.sh start
```

That's it! The script will:
- ✅ Build the Docker container
- ✅ Start the application on port 3000
- ✅ Start ngrok for HTTPS access
- ✅ Display the HTTPS URL

### 2. Open Your Browser

Visit the HTTPS URL shown in the output (e.g., `https://abc123.ngrok.io`)

### 3. Subscribe and Test

1. Enter a user ID
2. Click "Enable Push Notifications"
3. Grant permission
4. Click "Send Test Notification"

**Done!** 🎉

### Docker Commands

```bash
./docker-run.sh start    # Start everything
./docker-run.sh stop     # Stop containers
./docker-run.sh logs     # View logs
./docker-run.sh status   # Check status
./docker-run.sh backup   # Backup database
```

See [DOCKER.md](DOCKER.md) for more Docker commands.

---

## Native Installation (Without Docker)

### Step-by-Step Setup

### 1. Navigate to Demo Directory

```bash
cd demo
```

### 2. Install Dependencies

```bash
shards install
```

This will install:
- Kemal (web framework)
- SQLite3 (database)
- VAPID library (from parent directory)

### 3. Start the Server

**Option A: Using the run script (recommended)**

```bash
./run.sh
```

**Option B: Manual start**

```bash
crystal run src/server.cr
```

The server will start on `http://localhost:3000`

### 4. Set Up HTTPS with ngrok (Recommended)

Push notifications require HTTPS. Use ngrok for easy testing:

**In a new terminal:**

```bash
ngrok http 3000
```

ngrok will display something like:
```
Forwarding  https://abc123.ngrok.io -> http://localhost:3000
```

**Use the HTTPS URL** (e.g., `https://abc123.ngrok.io`)

### 5. Test Push Notifications

1. **Open the HTTPS URL in your browser**
   ```
   https://your-ngrok-url.ngrok.io
   ```

2. **Enter a User ID** (e.g., `testuser`)

3. **Click "Enable Push Notifications"**
   - Grant permission when prompted

4. **Send a test notification**
   - Click "Send Test Notification"
   - You should see a notification appear!

### 6. Try the Admin Interface

1. **Open the admin dashboard**
   ```
   https://your-ngrok-url.ngrok.io/admin.html
   ```

2. **Send a custom notification:**
   - Fill in the title and message
   - Leave "Target User" empty to send to all subscribers
   - Or enter a specific user ID
   - Click "Send Notification"

## What's Happening Behind the Scenes?

1. **VAPID Keys Generated**: On first run, ES256 keys are created and saved to `db/vapid_keys.pem`

2. **Database Created**: SQLite database created at `db/vapid_demo.db`

3. **Subscriptions Stored**: When you subscribe, your browser's push subscription is saved to the database

4. **Notifications Sent**: Server uses VAPID authentication to send notifications through the browser's push service

## Project Files

```
demo/
├── run.sh                 # Quick start script
├── src/
│   ├── server.cr          # Kemal web server
│   └── database.cr        # SQLite models
├── public/
│   ├── index.html         # Main demo page
│   ├── admin.html         # Admin dashboard
│   ├── app.js             # Frontend logic
│   ├── admin.js           # Admin logic
│   └── service-worker.js  # Push handler
└── db/                    # Created on first run
    ├── vapid_demo.db      # Subscriptions database
    └── vapid_keys.pem     # VAPID private key
```

## API Endpoints

Test with curl:

```bash
# Get public VAPID key
curl https://your-url.ngrok.io/api/vapid-public-key

# Health check
curl https://your-url.ngrok.io/api/health

# View subscriptions
curl https://your-url.ngrok.io/api/subscriptions

# Send notification to all
curl -X POST https://your-url.ngrok.io/api/send-notification \
  -H "Content-Type: application/json" \
  -d '{
    "title": "Hello World",
    "message": "Testing push notifications!"
  }'
```

## Troubleshooting

### "Notifications not working"

**Solution**: Use HTTPS via ngrok. Push notifications don't work on HTTP (except localhost in some browsers).

### "Permission denied"

**Solution**: Check browser notification settings. Reset permissions if needed.

### "Service worker registration failed"

**Solution**:
1. Open DevTools → Application → Service Workers
2. Click "Unregister" on any old workers
3. Refresh the page

### "Database error"

**Solution**: Delete and recreate:
```bash
rm db/vapid_demo.db
crystal run src/server.cr
```

## Next Steps

1. **Customize notifications** - Edit notification content and appearance
2. **Add user authentication** - Integrate with your auth system
3. **Scale up** - Move to PostgreSQL for production
4. **Deploy** - Use a production server with proper HTTPS
5. **Monitor** - Add logging and analytics

## Tips for Development

- **Browser DevTools**: Open DevTools → Application to inspect service workers and push subscriptions
- **Console Logs**: Check both browser and server console for debugging
- **Test Multiple Users**: Open in incognito/private windows with different user IDs
- **ngrok Replay**: Use ngrok's web interface at `http://localhost:4040` to inspect requests

## Need Help?

- 📖 See full [Demo README](README.md)
- 📚 Check [VAPID Library README](../README.md)
- 🔍 Review [Web Push API docs](https://developer.mozilla.org/en-US/docs/Web/API/Push_API)
- 🌐 Read [VAPID RFC 8292](https://tools.ietf.org/html/rfc8292)

---

**Happy pushing! 🔔**
