# Single-stage Dockerfile for VAPID Demo Application
# Using Ubuntu base for better OpenSSL compatibility

FROM crystallang/crystal:1.16.3

# Install runtime dependencies
RUN apt-get update && apt-get install -y \
    libsqlite3-dev \
    libssl-dev \
    libpcre3-dev \
    libevent-dev \
    && rm -rf /var/lib/apt/lists/*

# Set working directory
WORKDIR /app

# Copy library shard files first (demo depends on them)
COPY shard.yml ../
COPY src ../src

# Copy demo shard files
COPY demo/shard.yml demo/shard.lock* ./

# Install dependencies
RUN shards install

# Copy application source
COPY demo/src ./src

# Build the application
RUN crystal build src/server.cr \
    --release \
    -o vapid-demo

# No separate runtime stage - use same Crystal image
# This avoids library compatibility issues

# Copy public files
COPY demo/public ./public

# Create directories for data
RUN mkdir -p db

# Expose port
EXPOSE 3000

# Health check
HEALTHCHECK --interval=30s --timeout=3s --start-period=5s --retries=3 \
    CMD wget --no-verbose --tries=1 --spider http://localhost:3000/api/health || exit 1

# Run the application
CMD ["./vapid-demo"]
