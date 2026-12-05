#!/usr/bin/env bash
# 自己署名証明書の生成（検証用。本番は Let's Encrypt を使う: docs/https.md）
set -euo pipefail
cd "$(dirname "$0")/.."
mkdir -p certs
if [[ -f certs/server.key ]]; then
  echo "certs/server.key already exists - skip"; exit 0
fi
openssl req -x509 -nodes -days 365 -newkey rsa:2048 \
  -keyout certs/server.key -out certs/server.crt \
  -subj "/CN=app.example.local" \
  -addext "subjectAltName=DNS:app.example.local,DNS:static.example.local,IP:127.0.0.1"
chmod 600 certs/server.key
echo "generated: certs/server.crt / certs/server.key"
