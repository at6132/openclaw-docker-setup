#!/bin/bash
# OpenClaw Docker Setup Script
# Automated setup for browser automation in Docker containers
# Based on experience setting up on Hostinger VPS

set -e

echo "🦞 OpenClaw Docker Setup Script"
echo "================================"
echo ""

# Check if running in Docker
if [ ! -f /.dockerenv ]; then
    echo "⚠️  Warning: This script is designed to run inside a Docker container"
    read -p "Continue anyway? (y/n) " -n 1 -r
    echo
    if [[ ! $REPLY =~ ^[Yy]$ ]]; then
        exit 1
    fi
fi

# Step 1: Install Playwright Chromium
echo "📦 Step 1: Installing Playwright Chromium..."
if command -v npx &> /dev/null; then
    npx playwright install chromium
    echo "✅ Chromium installed"
else
    echo "❌ npx not found. Please install Node.js first"
    exit 1
fi

# Step 2: Find Chromium path
echo ""
echo "🔍 Step 2: Finding Chromium installation..."
CHROME_PATH="/home/node/.cache/ms-playwright/chromium-1208/chrome-linux64/chrome"
if [ -f "$CHROME_PATH" ]; then
    echo "✅ Found Chromium at: $CHROME_PATH"
else
    echo "⚠️  Chromium not found at expected location"
    echo "Searching for chrome binary..."
    CHROME_PATH=$(find ~/.cache/ms-playwright -name "chrome" -type f 2>/dev/null | head -n 1)
    if [ -z "$CHROME_PATH" ]; then
        echo "❌ Could not find Chromium. Installation may have failed."
        exit 1
    fi
    echo "✅ Found at: $CHROME_PATH"
fi

# Step 3: Check if we need root for system dependencies
echo ""
echo "🔧 Step 3: Checking system dependencies..."
MISSING_DEPS=()

check_lib() {
    if ! ldconfig -p | grep -q "$1"; then
        MISSING_DEPS+=("$1")
    fi
}

check_lib "libnss3"
check_lib "libnspr4"
check_lib "libatk1.0-0"
check_lib "libatk-bridge2.0-0"
check_lib "libcups2"
check_lib "libdrm2"

if [ ${#MISSING_DEPS[@]} -eq 0 ]; then
    echo "✅ All system dependencies present"
else
    echo "⚠️  Missing system libraries:"
    printf '   - %s\n' "${MISSING_DEPS[@]}"
    echo ""
    echo "To install (requires root):"
    echo "docker exec -u root <container-name> bash -c \"apt-get update && apt-get install -y libnss3 libnspr4 libatk1.0-0 libatk-bridge2.0-0 libcups2 libdrm2 libxkbcommon0 libxcomposite1 libxdamage1 libxfixes3 libxrandr2 libgbm1 libasound2\""
    echo ""
    read -p "Run install now? (requires root) (y/n) " -n 1 -r
    echo
    if [[ $REPLY =~ ^[Yy]$ ]]; then
        if [ "$EUID" -ne 0 ]; then
            echo "❌ This script needs to be run as root to install dependencies"
            echo "Try: sudo bash $0"
            exit 1
        fi
        apt-get update
        apt-get install -y libnss3 libnspr4 libatk1.0-0 libatk-bridge2.0-0 libcups2 libdrm2 libxkbcommon0 libxcomposite1 libxdamage1 libxfixes3 libxrandr2 libgbm1 libasound2
        echo "✅ Dependencies installed"
    fi
fi

# Step 4: Update OpenClaw config
echo ""
echo "⚙️  Step 4: OpenClaw configuration"
echo "Add this to your openclaw.json:"
echo ""
cat << EOF
{
  "browser": {
    "enabled": true,
    "headless": true,
    "noSandbox": true,
    "executablePath": "$CHROME_PATH"
  }
}
EOF

echo ""
echo "✅ Setup complete!"
echo ""
echo "Next steps:"
echo "1. Update openclaw.json with the browser config above"
echo "2. Restart OpenClaw gateway"
echo "3. Test browser automation"
echo ""
echo "🦞 Happy clawing!"
