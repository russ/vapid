#!/bin/bash

# VAPID Demo Server Runner
# This script sets up and runs the VAPID push notification demo

set -e

echo "================================"
echo "  VAPID Push Notifications Demo"
echo "================================"
echo ""

# Check if Crystal is installed
if ! command -v crystal &> /dev/null; then
    echo "❌ Error: Crystal is not installed"
    echo "   Install from: https://crystal-lang.org/install/"
    exit 1
fi

echo "✓ Crystal installed: $(crystal --version | head -n1)"

# Install dependencies if needed
if [ ! -d "lib" ]; then
    echo ""
    echo "📦 Installing dependencies..."
    shards install
else
    echo "✓ Dependencies already installed"
fi

# Create directories if they don't exist
mkdir -p db public

echo ""
echo "🚀 Starting VAPID Demo Server..."
echo ""
echo "================================"
echo "  Access URLs:"
echo "================================"
echo "  Main Demo:  http://localhost:3000"
echo "  Admin:      http://localhost:3000/admin.html"
echo "  API Health: http://localhost:3000/api/health"
echo "================================"
echo ""
echo "💡 For HTTPS (required for push notifications):"
echo "   1. In another terminal, run: ngrok http 3000"
echo "   2. Use the HTTPS URL provided by ngrok"
echo ""
echo "Press Ctrl+C to stop the server"
echo "================================"
echo ""

# Run the server
crystal run src/server.cr
