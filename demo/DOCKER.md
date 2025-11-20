# Docker Setup for VAPID Demo

Complete Docker configuration for running the VAPID push notifications demo in containers.

## Quick Start

### 1. Start Everything (with ngrok for HTTPS)

```bash
docker compose up -d
```

This will start:
- **vapid-demo**: The main application on port 3000
- **ngrok**: HTTPS tunnel with web interface on port 4040

### 2. Get Your HTTPS URL

Visit the ngrok web interface:
```bash
open http://localhost:4040
```

Or use curl:
```bash
curl -s http://localhost:4040/api/tunnels | jq -r '.tunnels[0].public_url'
```

### 3. Access the Application

Use the HTTPS URL from ngrok:
```
https://your-random-id.ngrok.io
```

### 4. Stop Everything

```bash
docker compose down
```

## Detailed Usage

### Build and Run

```bash
# Build the image
docker compose build

# Start in foreground (see logs)
docker compose up

# Start in background (detached)
docker compose up -d

# View logs
docker compose logs -f

# View logs for specific service
docker compose logs -f vapid-demo
```

### Run Without ngrok

If you already have HTTPS set up or just want to test locally:

```bash
docker compose up vapid-demo
```

Access at: `http://localhost:3000`

### Run with Database Backups

Enable the backup service:

```bash
docker compose --profile backup up -d
```

Backups will be created in `./backups/` directory daily.

## Environment Configuration

### Using Environment Variables

Create a `.env` file:

```bash
cp .env.example .env
# Edit .env with your settings
```

Example `.env`:
```env
KEMAL_ENV=production
PORT=3000
DATABASE_PATH=/app/db/vapid_demo.db
VAPID_KEYS_PATH=/app/db/vapid_keys.pem
VAPID_SUBJECT=mailto:admin@example.com
LOG_LEVEL=info
```

### Using ngrok Auth Token (Optional)

For custom domains and persistent URLs:

1. Get your auth token from [ngrok dashboard](https://dashboard.ngrok.com)
2. Add to `.env`:
   ```env
   NGROK_AUTHTOKEN=your_token_here
   ```
3. Restart:
   ```bash
   docker compose up -d ngrok
   ```

## Docker Services

### Main Application (vapid-demo)

- **Image**: Built from `Dockerfile`
- **Port**: 3000
- **Volumes**:
  - `vapid-data:/app/db` - Persistent database and keys
  - `./public:/app/public:ro` - Public files (read-only)
- **Health Check**: `/api/health` endpoint
- **Restart Policy**: unless-stopped

### ngrok Service

- **Image**: `ngrok/ngrok:latest`
- **Port**: 4040 (web interface)
- **Purpose**: HTTPS tunneling for development/testing
- **Depends On**: vapid-demo

### Backup Service (Optional)

- **Image**: `alpine:3.19`
- **Volume**: `./backups` for backup storage
- **Schedule**: Daily (configurable)
- **Retention**: Last 7 backups
- **Profile**: backup (must be explicitly enabled)

## Volume Management

### View Volumes

```bash
docker volume ls | grep vapid
```

### Inspect Volume

```bash
docker volume inspect vapid-demo-data
```

### Backup Database Manually

```bash
# Copy database from container
docker cp vapid-demo:/app/db/vapid_demo.db ./backup.db

# Or use volume directly
docker run --rm \
  -v vapid-demo-data:/data \
  -v $(pwd):/backup \
  alpine cp /data/vapid_demo.db /backup/backup.db
```

### Restore Database

```bash
# Stop the application
docker compose stop vapid-demo

# Restore database
docker run --rm \
  -v vapid-demo-data:/data \
  -v $(pwd):/backup \
  alpine cp /backup/backup.db /data/vapid_demo.db

# Restart application
docker compose start vapid-demo
```

### Clean Up Volumes

```bash
# Remove specific volume (WARNING: deletes all data!)
docker volume rm vapid-demo-data

# Remove all unused volumes
docker volume prune
```

## Network Configuration

### Access Between Services

Services can communicate using their service names:
- From ngrok: `http://vapid-demo:3000`
- From backup: Access volumes directly

### Expose to Host Network

Modify `docker compose.yml`:
```yaml
services:
  vapid-demo:
    network_mode: "host"
    # Remove ports section when using host network
```

## Production Deployment

### Build Production Image

```bash
docker compose build --no-cache
```

### Run in Production Mode

```bash
# Use production compose file
docker compose -f docker compose.yml -f docker compose.prod.yml up -d
```

### Enable Automatic Backups

```bash
docker compose --profile backup up -d
```

### Monitor Health

```bash
# Check container health
docker ps

# View health check logs
docker inspect vapid-demo | jq '.[0].State.Health'
```

### Resource Limits

Add to `docker compose.yml`:
```yaml
services:
  vapid-demo:
    deploy:
      resources:
        limits:
          cpus: '1'
          memory: 512M
        reservations:
          cpus: '0.5'
          memory: 256M
```

## Troubleshooting

### Application Won't Start

```bash
# Check logs
docker compose logs vapid-demo

# Check if port is in use
lsof -i :3000

# Restart service
docker compose restart vapid-demo
```

### Database Locked Error

```bash
# Stop all services
docker compose down

# Remove lock files
docker run --rm \
  -v vapid-demo-data:/data \
  alpine rm -f /data/*.db-shm /data/*.db-wal

# Restart
docker compose up -d
```

### ngrok Not Working

```bash
# Check ngrok logs
docker compose logs ngrok

# Restart ngrok
docker compose restart ngrok

# Check web interface
curl http://localhost:4040/api/tunnels
```

### Rebuild Without Cache

```bash
docker compose build --no-cache
docker compose up -d --force-recreate
```

### Reset Everything

```bash
# Stop and remove containers, networks
docker compose down

# Remove volumes (WARNING: deletes all data!)
docker compose down -v

# Remove images
docker compose down --rmi all

# Start fresh
docker compose up -d
```

## Advanced Usage

### Custom Dockerfile

Modify `Dockerfile` for custom builds:
```dockerfile
# Add custom packages
RUN apk add --no-cache your-package

# Set environment variables
ENV CUSTOM_VAR=value
```

### Multiple Instances

Run multiple instances on different ports:
```bash
# Instance 1
PORT=3000 docker compose up -d

# Instance 2
PORT=3001 docker compose -p vapid-demo-2 up -d
```

### Development Mode

Mount source code for live reloading:
```yaml
services:
  vapid-demo:
    volumes:
      - ./src:/app/src
      - ./public:/app/public
    command: crystal run src/server.cr
```

### Using with External Database

Modify to use PostgreSQL:
```yaml
services:
  postgres:
    image: postgres:16-alpine
    environment:
      POSTGRES_DB: vapid
      POSTGRES_USER: vapid
      POSTGRES_PASSWORD: secret
    volumes:
      - postgres-data:/var/lib/postgresql/data

  vapid-demo:
    environment:
      DATABASE_URL: postgres://vapid:secret@postgres:5432/vapid
    depends_on:
      - postgres
```

## Security Best Practices

1. **Don't expose database volume** to host in production
2. **Use secrets** for sensitive data (not environment variables)
3. **Run as non-root** (already configured)
4. **Keep images updated**: `docker compose pull && docker compose up -d`
5. **Use specific image tags** instead of `latest`
6. **Scan for vulnerabilities**: `docker scan vapid-demo`

## Performance Optimization

### Multi-Stage Build Benefits
- **Smaller images**: Runtime image is ~50MB vs ~500MB
- **Faster deploys**: Less to download and start
- **More secure**: No build tools in production

### Resource Usage
- **Memory**: ~30-50MB typical
- **CPU**: Minimal, spikes during notification sends
- **Disk**: Database grows with subscriptions (~1KB per subscription)

### Scaling

Horizontal scaling with load balancer:
```yaml
services:
  vapid-demo:
    deploy:
      replicas: 3

  nginx:
    image: nginx:alpine
    ports:
      - "80:80"
    depends_on:
      - vapid-demo
```

## Useful Commands

```bash
# Container shell access
docker compose exec vapid-demo sh

# Database shell
docker compose exec vapid-demo sqlite3 /app/db/vapid_demo.db

# Check resource usage
docker stats vapid-demo

# View container details
docker compose ps
docker inspect vapid-demo

# Export logs
docker compose logs --no-color > logs.txt

# Update and restart
docker compose pull
docker compose up -d
```

## Integration with CI/CD

### GitHub Actions Example

```yaml
name: Build and Deploy

on:
  push:
    branches: [main]

jobs:
  deploy:
    runs-on: ubuntu-latest
    steps:
      - uses: actions/checkout@v3

      - name: Build and push
        run: |
          docker compose build
          docker compose push

      - name: Deploy
        run: |
          ssh user@server "cd /app && docker compose pull && docker compose up -d"
```

## Support

- 📖 Main README: [README.md](README.md)
- 🚀 Quick Start: [QUICKSTART.md](QUICKSTART.md)
- 🐳 Docker Hub: (publish your image here)
- 💬 Issues: Report on GitHub

---

**Built with Crystal 💎 Running in Docker 🐳**
