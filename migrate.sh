#!/bin/bash
# ============================================================
# Victoria Migration Script — run this on Coral BEFORE moving
# Packages up Victoria's entire brain into one file
# ============================================================

set -e

GREEN='\033[0;32m'
CYAN='\033[0;36m'
BOLD='\033[1m'
NC='\033[0m'

echo ""
echo -e "${CYAN}${BOLD}⚡ Victoria — Packing up for the move${NC}"
echo ""

WORKSPACE="/root/.openclaw/workspace"
OUTPUT="$HOME/victoria-backup-$(date +%Y%m%d).tar.gz"

echo "Packing workspace..."
tar -czf "$OUTPUT" \
    --exclude="$WORKSPACE/node_modules" \
    --exclude="$WORKSPACE/cursor-for-pms/node_modules" \
    --exclude="$WORKSPACE/.next" \
    --exclude="$WORKSPACE/cursor-for-pms/.next" \
    -C / \
    "root/.openclaw/workspace"

SIZE=$(du -sh "$OUTPUT" | cut -f1)
echo -e "${GREEN}✓ Backup created: $OUTPUT ($SIZE)${NC}"
echo ""
echo "Now download this file to your Mac:"
echo "  (use the Coral dashboard file manager, or scp)"
echo ""
echo "Then run the install script on your Mac and"
echo "provide this file when it asks for a backup."
echo ""
