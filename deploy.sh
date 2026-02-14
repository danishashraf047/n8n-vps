#!/bin/bash

# ===== LOAD CONFIG =====
CONFIG_FILE="deploy.config"

if [ ! -f "$CONFIG_FILE" ]; then
    echo "❌ Configuration file '$CONFIG_FILE' not found!"
    exit 1
fi

# Source the configuration file
source "$CONFIG_FILE"

echo "🚀 Starting n8n deployment..."
echo "📍 Target: ${USER}@${SERVER}:${PORT}"
echo "🌐 URL: ${N8N_URL}"
echo ""

# ----------------------------
# Check docker-compose.yml
# ----------------------------
if [ ! -f "$LOCAL_COMPOSE_FILE" ]; then
    echo "❌ docker-compose.yml not found in current directory."
    exit 1
fi

# ----------------------------
# Check .env exists
# ----------------------------
if [ ! -f "$LOCAL_ENV_FILE" ]; then
    echo "❌ .env file not found in current directory."
    exit 1
fi

# ----------------------------
# Check custom folder exists
# ----------------------------
if [ ! -d "$LOCAL_CUSTOM_DIR" ]; then
    echo "❌ Custom folder '$LOCAL_CUSTOM_DIR' not found in current directory."
    exit 1
fi

# ----------------------------
# Check Dockerfile exists
# ----------------------------
if [ ! -f "$LOCAL_CUSTOM_DIR/Dockerfile" ]; then
    echo "❌ Dockerfile not found in '$LOCAL_CUSTOM_DIR' directory."
    exit 1
fi

# ----------------------------
# Run remote setup
# ----------------------------
echo "🔧 Running remote setup..."

ssh -p $PORT ${USER}@${SERVER} << EOF

set -e

echo "🔄 Updating system..."
apt update && apt upgrade -y

# Install Docker if missing
if ! command -v docker &> /dev/null
then
    echo "🐳 Installing Docker..."
    curl -fsSL https://get.docker.com -o get-docker.sh
    sh get-docker.sh
    rm get-docker.sh
else
    echo "✅ Docker already installed."
fi

# Install Docker Compose v2 if missing
if ! docker compose version &> /dev/null
then
    echo "📦 Installing Docker Compose v2..."
    apt install docker-compose-v2 -y
else
    echo "✅ Docker Compose v2 already installed."
fi

# Create n8n directory if missing
if [ ! -d $REMOTE_DIR ]; then
    echo "📁 Creating $REMOTE_DIR directory..."
    mkdir -p $REMOTE_DIR
else
    echo "✅ $REMOTE_DIR already exists."
fi

EOF

# ----------------------------
# Upload Files
# ----------------------------
echo "📤 Uploading docker-compose.yml..."
scp -P $PORT $LOCAL_COMPOSE_FILE ${USER}@${SERVER}:${REMOTE_DIR}/docker-compose.yml

echo "📤 Uploading .env..."
scp -P $PORT $LOCAL_ENV_FILE ${USER}@${SERVER}:${REMOTE_DIR}/.env

echo "📤 Uploading custom folder (including Dockerfile)..."
scp -r -P $PORT $LOCAL_CUSTOM_DIR ${USER}@${SERVER}:${REMOTE_DIR}/

# ----------------------------
# Build and Start Services
# ----------------------------
echo "🔨 Building and starting services..."

ssh -p $PORT ${USER}@${SERVER} << EOF

set -e

cd $REMOTE_DIR

# Stop any existing containers
echo "🛑 Stopping existing n8n containers..."
docker compose down

# Remove old images to force rebuild
echo "🗑️  Removing old n8n custom image..."
docker rmi n8n-n8n:latest 2>/dev/null || echo "No old image to remove."

# Build the custom image with no cache
echo "🔨 Building custom n8n image..."
docker compose build --no-cache

# Start the services
echo "🚀 Starting n8n..."
docker compose up -d

# Wait a moment for services to start
sleep 5

# Show running containers
echo ""
echo "📊 Container status:"
docker compose ps

# Show recent logs
echo ""
echo "📜 Recent logs:"
docker compose logs --tail=20

echo ""
echo "🎉 n8n deployment complete!"
echo "🌐 Access n8n at: $N8N_URL"

# Test if n8n is responding
echo ""
echo "🔍 Testing n8n availability..."
if curl -k -s -o /dev/null -w "%{http_code}" $N8N_URL | grep -q "200\|302"; then
    echo "✅ n8n is responding!"
else
    echo "⚠️  n8n might not be ready yet. Check logs with: docker compose logs -f"
fi

EOF

echo ""
echo "✅ All done!"
echo "🌐 Access your n8n instance at: $N8N_URL"