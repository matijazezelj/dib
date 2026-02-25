#!/usr/bin/env bash
set -euo pipefail

# ============================================
# DIB Password Generator
# Generates secure random passwords
# ============================================

LENGTH="${1:-24}"
openssl rand -base64 "$LENGTH" | tr -d '/+=' | head -c "$LENGTH"
echo ""
