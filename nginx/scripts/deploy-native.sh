#!/usr/bin/env bash
# Ubuntu ネイティブ nginx への適用（必ず backup -> nginx -t -> reload の順）
set -euo pipefail
cd "$(dirname "$0")/.."

TS=$(date +%Y%m%d-%H%M%S)
echo "[1/4] backup: /etc/nginx.bak-$TS"
sudo cp -a /etc/nginx "/etc/nginx.bak-$TS"

echo "[2/4] place configs"
sudo mkdir -p /etc/nginx/snippets /var/cache/nginx/proxy_cache
sudo cp config/snippets/*.conf /etc/nginx/snippets/
sudo cp config/conf.d/*.conf  /etc/nginx/conf.d/
# 注意: ネイティブの nginx.conf はディストリビューションのものを使い、
#       http {} 内の include と zone 定義は docs/native-ubuntu.md の差分を適用すること。

echo "[3/4] test"
sudo nginx -t

echo "[4/4] reload (not restart)"
sudo systemctl reload nginx
sudo systemctl --no-pager status nginx | head -5
echo "done. rollback: sudo cp -a /etc/nginx.bak-$TS/. /etc/nginx/ && sudo nginx -t && sudo systemctl reload nginx"
