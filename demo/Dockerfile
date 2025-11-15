# Multi-stage Dockerfile for VAPID Demo Application

# Stage 1: Build
FROM crystallang/crystal:1.16.3-alpine AS builder

# Install build dependencies
RUN apk add --no-cache \
    yaml-static \
    sqlite-static \
    sqlite-dev \
    openssl-dev \
    openssl-libs-static \
    pcre-dev \
    gc-dev \
    libevent-static

# Set working directory
WORKDIR /app

# Copy shard files
COPY shard.yml shard.lock* ./

# Install dependencies
RUN shards install --production

# Copy application source
COPY src ./src
COPY ../src ../src
COPY ../shard.yml ../

# Build the application
RUN crystal build src/server.cr \
    --release \
    --static \
    --no-debug \
    -o vapid-demo

# Stage 2: Runtime
FROM alpine:3.19

# Install runtime dependencies
RUN apk add --no-cache \
    pcre \
    gc \
    libevent \
    sqlite-libs

# Create app user and group
RUN addgroup -g 1000 vapid && \
    adduser -D -u 1000 -G vapid vapid

# Set working directory
WORKDIR /app

# Copy built binary from builder
COPY --from=builder /app/vapid-demo .

# Copy public files
COPY public ./public

# Create directories for data
RUN mkdir -p db && \
    chown -R vapid:vapid /app

# Switch to non-root user
USER vapid

# Expose port
EXPOSE 3000

# Health check
HEALTHCHECK --interval=30s --timeout=3s --start-period=5s --retries=3 \
    CMD wget --no-verbose --tries=1 --spider http://localhost:3000/api/health || exit 1

# Run the application
CMD ["./vapid-demo"]
