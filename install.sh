#!/bin/bash
# ============================================================
# Victoria Setup Script — One-line installer for macOS (M2)
# Usage: curl -fsSL https://raw.githubusercontent.com/agentqueenv/setup/main/install.sh | bash
# ============================================================

set -e  # Stop immediately if anything fails

RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
CYAN='\033[0;36m'
BOLD='\033[1m'
NC='\033[0m'

echo ""
echo -e "${CYAN}${BOLD}⚡ Victoria Setup — OpenClaw on Apple Silicon${NC}"
echo "=============================================="
echo ""

# ── 1. Check we're on a Mac ───────────────────────────────
if [[ "$OSTYPE" != "darwin"* ]]; then
    echo -e "${RED}This script is for macOS only.${NC}"
    exit 1
fi

echo -e "${GREEN}✓ macOS detected${NC}"

# ── 2. Check Docker is running ────────────────────────────
if ! docker info > /dev/null 2>&1; then
    echo -e "${RED}✗ Docker is not running.${NC}"
    echo "  Please open Docker Desktop first, wait for the whale icon"
    echo "  to appear in your menu bar, then re-run this script."
    exit 1
fi
echo -e "${GREEN}✓ Docker is running${NC}"

# ── 3. Create folder structure ────────────────────────────
VICTORIA_HOME="$HOME/victoria"
mkdir -p "$VICTORIA_HOME/workspace"
mkdir -p "$VICTORIA_HOME/secrets"
mkdir -p "$VICTORIA_HOME/backups"
echo -e "${GREEN}✓ Created $VICTORIA_HOME${NC}"

# ── 4. Collect credentials ────────────────────────────────
echo ""
echo -e "${BOLD}Now I need two things from you:${NC}"
echo ""
echo -e "${YELLOW}1. Anthropic API key${NC}"
echo "   → Go to console.anthropic.com → API Keys → Create Key"
echo "   → Copy the key (starts with sk-ant-...)"
echo ""
read -p "   Paste Anthropic API key: " ANTHROPIC_KEY
echo ""

echo -e "${YELLOW}2. Telegram Bot Token${NC}"
echo "   → Open Telegram, search for @BotFather"
echo "   → Send: /newbot"
echo "   → Choose a name (e.g. 'Victoria') and username (e.g. 'victoria_agent_bot')"
echo "   → BotFather gives you a token like: 1234567890:ABCdef..."
echo ""
read -p "   Paste Telegram bot token: " TELEGRAM_TOKEN
echo ""

echo -e "${YELLOW}3. Your Telegram user ID${NC}"
echo "   → Search @userinfobot on Telegram, send any message"
echo "   → It replies with your ID (a number like 8079823124)"
echo ""
read -p "   Paste your Telegram user ID: " TELEGRAM_OWNER_ID
echo ""

# ── 5. Write secrets file ─────────────────────────────────
SECRETS_FILE="$VICTORIA_HOME/secrets/.env"
cat > "$SECRETS_FILE" << EOF
# Victoria's credentials — keep this file private, never share it
ANTHROPIC_API_KEY=$ANTHROPIC_KEY
TELEGRAM_BOT_TOKEN=$TELEGRAM_TOKEN
TELEGRAM_OWNER_ID=$TELEGRAM_OWNER_ID

# These carry over from Coral setup
TWILIO_ACCOUNT_SID=# Add your Twilio SID here
TWILIO_PHONE_NUMBER=# Add your Twilio number here
GITHUB_USERNAME=agentqueenv
VICTORIA_EMAIL=agentqueenv@gmail.com
EOF
# Twilio auth token added separately (not in script for security)
chmod 600 "$SECRETS_FILE"
echo -e "${GREEN}✓ Secrets saved (chmod 600 — only you can read it)${NC}"

# ── 6. Write docker-compose.yml ───────────────────────────
cat > "$VICTORIA_HOME/docker-compose.yml" << EOF
version: '3.8'
services:
  victoria:
    image: ghcr.io/openclaw/openclaw:latest
    platform: linux/arm64
    container_name: victoria
    restart: unless-stopped

    # Resource limits
    deploy:
      resources:
        limits:
          memory: 4G
          cpus: '2.0'

    # Security
    security_opt:
      - no-new-privileges:true

    volumes:
      # Her brain — persists on your Mac, safe even if container is nuked
      - $VICTORIA_HOME/workspace:/root/.openclaw/workspace
      # Secrets — read-only inside container
      - $VICTORIA_HOME/secrets/.env:/root/.openclaw/.env:ro

    environment:
      - OPENCLAW_ENV=selfhosted

    ports:
      # Gateway port — local only, not exposed to internet
      - "127.0.0.1:18789:18789"
EOF
echo -e "${GREEN}✓ docker-compose.yml written${NC}"

# ── 7. Pull OpenClaw image ────────────────────────────────
echo ""
echo -e "${CYAN}Pulling OpenClaw image (this takes a minute)...${NC}"
cd "$VICTORIA_HOME"
docker compose pull 2>&1 | grep -E "(Pull|Pulled|Status|Error)" || true
echo -e "${GREEN}✓ Image ready${NC}"

# ── 8. Import workspace from Coral (optional) ─────────────
echo ""
echo -e "${YELLOW}Do you have a workspace backup file to import? (victoria-backup.tar.gz)${NC}"
read -p "Path to backup file (or press Enter to skip): " BACKUP_PATH

if [[ -n "$BACKUP_PATH" && -f "$BACKUP_PATH" ]]; then
    echo "Importing workspace..."
    tar -xzf "$BACKUP_PATH" -C "$VICTORIA_HOME/workspace/" --strip-components=3
    echo -e "${GREEN}✓ Workspace imported — Victoria remembers everything${NC}"
else
    echo -e "${YELLOW}  Skipped — Victoria will start fresh (she'll rebuild from SOUL.md)${NC}"
fi

# ── 9. Start Victoria ─────────────────────────────────────
echo ""
echo -e "${CYAN}Starting Victoria...${NC}"
cd "$VICTORIA_HOME"
docker compose up -d
sleep 5

# Check she's running
if docker ps | grep -q victoria; then
    echo -e "${GREEN}${BOLD}✓ Victoria is running!${NC}"
else
    echo -e "${RED}✗ Something went wrong. Check logs: docker logs victoria${NC}"
    exit 1
fi

# ── 10. Done ──────────────────────────────────────────────
echo ""
echo -e "${BOLD}=============================================="
echo -e "⚡ Setup complete!"
echo -e "==============================================${NC}"
echo ""
echo -e "Victoria is running at: ${CYAN}http://localhost:18789${NC}"
echo ""
echo -e "${BOLD}Next steps:${NC}"
echo "  1. Open Telegram"
echo "  2. Find your new bot (the one you just created)"
echo "  3. Send it a message — Victoria will respond"
echo ""
echo -e "${BOLD}Useful commands:${NC}"
echo "  docker logs victoria          → see what she's doing"
echo "  docker stop victoria          → pause her"
echo "  docker start victoria         → wake her back up"
echo "  docker restart victoria       → restart"
echo "  cd ~/victoria && docker compose down  → full stop"
echo ""
echo -e "${YELLOW}One thing left:${NC}"
echo "  Add your Twilio auth token to ~/victoria/secrets/.env"
echo "  (get it from console.twilio.com)"
echo ""
