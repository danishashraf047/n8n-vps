#!/bin/bash

# Load config
source deploy.config

echo "🔍 Checking n8n health..."
echo "🌐 URL: $N8N_URL"
echo ""

# Test HTTPS endpoint
HTTP_CODE=$(curl -k -s -o /dev/null -w "%{http_code}" $N8N_URL)

if [ "$HTTP_CODE" = "200" ] || [ "$HTTP_CODE" = "302" ]; then
    echo "✅ n8n is healthy! (HTTP $HTTP_CODE)"
else
    echo "❌ n8n is not responding properly (HTTP $HTTP_CODE)"
    echo ""
    echo "📜 Recent logs from server:"
    ssh -p $PORT ${USER}@${SERVER} "cd $REMOTE_DIR && docker compose logs --tail=30"
fi