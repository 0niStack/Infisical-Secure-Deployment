#!/usr/bin/env bash
# Create .env from .env.example and fill secrets (never overwrites existing values)
set -euo pipefail
cd "$(dirname "$0")/.."
[ -f .env ] || cp .env.example .env
fill() { # key value
  if grep -qE "^$1=$" .env; then sed -i "s|^$1=$|$1=$2|" .env; echo "generated $1"; fi
}
fill POSTGRES_PASSWORD "$(openssl rand -hex 16)"
fill ENCRYPTION_KEY   "$(openssl rand -hex 16)"
fill AUTH_SECRET      "$(openssl rand -base64 32 | tr -d '\n' | tr '/+' '_-')"
chmod 600 .env
echo ".env ready - edit DOMAIN / SITE_URL / TLS_MODE, then run: make up"
