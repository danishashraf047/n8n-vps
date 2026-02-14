#!/bin/bash

# Load config
source deploy.config

echo "📜 Viewing n8n logs from $N8N_URL"
echo "Press Ctrl+C to exit"
echo ""

ssh -p $PORT ${USER}@${SERVER} "cd $REMOTE_DIR && docker compose logs -f"