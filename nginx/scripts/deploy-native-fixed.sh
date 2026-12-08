#!/usr/bin/env bash
# Ubuntu ネイティブ nginx への portfolio 適用（修正版ドラフト・2026-12-06）
#
# 元の deploy-native.sh の不備を修正:
#   1. upstream app1/app2 (Docker名) -> 127.0.0.1:3001/3002 + backend server を追加
#   2. limit_req_zone / proxy_cache_path / json_combined を conf.d/00-portfolio-zones.conf として配置
#   3. 80/443 は既存サイトと衝突するため 8082/8444 で待ち受ける
#   4. TLS証明書・.htpasswd・html を配置先へコピー（無ければ開始前に停止）
#
# 使い方:
#   ./deploy-native-fixed.sh          # ドライラン（変換結果の表示のみ、/etc に触らない）
#   ./deploy-native-fixed.sh --apply  # backup -> 配置 -> nginx -t -> reload
set -euo pipefail
cd "$(dirname "$0")/.."   # リポジトリの nginx/ ルート想定

APPLY=0
[[ "${1:-}" == "--apply" ]] && APPLY=1

HTTP_PORT=8082
TLS_PORT=8444
WEBROOT=/var/www/portfolio

# --- 前提チェック（/etc に触る前に全部確認する） ---
# 変換に必要な設定・html が無ければドライランでも止まる。
for f in config/conf.d/10-static.conf config/conf.d/20-app.conf \
         config/conf.d/30-tls.conf html/static/index.html; do
  [[ -f "$f" ]] || { echo "ERROR: $f が無い。nginx/ ルートで実行しているか確認すること" >&2; exit 1; }
done
# 証明書・.htpasswd は適用時にだけ必須。ドライランでは警告のみ（変換結果は先に見られる）。
for f in certs/server.crt certs/server.key .htpasswd; do
  if [[ ! -f "$f" ]]; then
    if [[ $APPLY -eq 1 ]]; then
      echo "ERROR: $f が無い。先に用意してから再実行すること" >&2; exit 1
    fi
    echo "WARN: $f が無い（ドライランは続行。--apply の前に用意が必要）" >&2
  fi
done

STAGE=$(mktemp -d)
trap 'rm -rf "$STAGE"' EXIT
mkdir -p "$STAGE/conf.d" "$STAGE/snippets"

# --- zones + ログ形式（Docker版 nginx.conf から移植） ---
cat > "$STAGE/conf.d/00-portfolio-zones.conf" <<'EOF'
# portfolio 用: レート制限ゾーン / プロキシキャッシュ / 構造化ログ
# (Ubuntu の nginx.conf は http{} 内で conf.d/*.conf を include する)
log_format  json_combined  escape=json
    '{"time":"$time_iso8601","remote":"$remote_addr","host":"$host",'
    '"method":"$request_method","uri":"$request_uri","status":$status,'
    '"bytes":$body_bytes_sent,"ua":"$http_user_agent","rt":$request_time}';
limit_req_zone   $binary_remote_addr  zone=req_limit:10m   rate=10r/s;
limit_conn_zone  $binary_remote_addr  zone=conn_limit:10m;
proxy_cache_path  /var/cache/nginx/proxy_cache
                  levels=1:2 keys_zone=app_cache:10m
                  max_size=200m inactive=60m use_temp_path=off;
EOF

# --- backend 代用 server（Docker の app1/app2 コンテナの代わり。外には開かない） ---
cat > "$STAGE/conf.d/15-portfolio-backends.conf" <<EOF
server {
    listen 127.0.0.1:3001;
    server_name _;
    root $WEBROOT/backend/app1;
    index index.html;
    access_log /var/log/nginx/backend-app1.access.log;
}
server {
    listen 127.0.0.1:3002;
    server_name _;
    root $WEBROOT/backend/app2;
    index index.html;
    access_log /var/log/nginx/backend-app2.access.log;
}
EOF

# --- 8082 のデフォルトサーバ（Docker 版 00-default の未知 Host 遮断 + healthz を移植） ---
# これが無いと 8082 の未知 Host は最初に読み込まれた static サイトに落ちてしまう。
cat > "$STAGE/conf.d/05-portfolio-default.conf" <<EOF
server {
    listen       $HTTP_PORT default_server;
    server_name  _;
    location = /healthz {
        access_log  off;
        default_type  text/plain;
        return  200 "ok\n";
    }
    location / {
        return  444;
    }
}
EOF

# --- 既存 conf.d をネイティブ用に変換 ---
# 00-default は 80 のまま既存と衝突するので配置しない（8082 版は上の 05 で代替）
for src in config/conf.d/10-static.conf config/conf.d/20-app.conf config/conf.d/30-tls.conf; do
  base=$(basename "$src")
  sed -e "s/listen       80;/listen       $HTTP_PORT;/" \
      -e "s/listen       443 ssl;/listen       $TLS_PORT ssl;/" \
      -e "s|server  app1:80|server  127.0.0.1:3001|" \
      -e "s|server  app2:80|server  127.0.0.1:3002|" \
      -e "s|/usr/share/nginx/html|$WEBROOT|g" \
      -e "s/^    http2  on;/    # http2 は 1.24 では listen 側に書く記法のため無効化（必要なら listen $TLS_PORT ssl http2;）/" \
      "$src" > "$STAGE/conf.d/$base"
done
cp config/snippets/*.conf "$STAGE/snippets/"

echo "=== 変換結果（配置予定） ==="
grep -RnE 'listen|server  127|root ' "$STAGE/conf.d" || true

if [[ $APPLY -eq 0 ]]; then
  echo
  echo "ドライラン完了。適用するには --apply を付けて再実行。"
  echo "適用後に必要な ufw: sudo ufw allow $HTTP_PORT/tcp && sudo ufw allow $TLS_PORT/tcp"
  exit 0
fi

# --- 適用 ---
TS=$(date +%Y%m%d-%H%M%S)
echo "[1/5] backup: /etc/nginx.bak-$TS"
sudo cp -a /etc/nginx "/etc/nginx.bak-$TS"

echo "[2/5] place configs / certs / htpasswd / html"
sudo mkdir -p /etc/nginx/snippets /etc/nginx/certs "$WEBROOT"
sudo install -d -o www-data -g www-data /var/cache/nginx/proxy_cache
sudo cp "$STAGE/conf.d/"*.conf /etc/nginx/conf.d/
sudo cp "$STAGE/snippets/"*.conf /etc/nginx/snippets/
sudo cp certs/server.crt /etc/nginx/certs/server.crt
sudo install -m 600 certs/server.key /etc/nginx/certs/server.key
sudo install -m 640 -o root -g www-data .htpasswd /etc/nginx/.htpasswd
sudo cp -a html/. "$WEBROOT/"
sudo chmod -R a+rX "$WEBROOT"

# 配置したファイル一覧（ロールバックで「新規追加分」を消すために必要。
# バックアップを上書きコピーするだけでは新規ファイルが残り、壊れた設定が居座る）
PLACED="/etc/nginx/conf.d/00-portfolio-zones.conf /etc/nginx/conf.d/05-portfolio-default.conf
/etc/nginx/conf.d/10-static.conf /etc/nginx/conf.d/15-portfolio-backends.conf
/etc/nginx/conf.d/20-app.conf /etc/nginx/conf.d/30-tls.conf"

echo "[3/5] test"
if ! sudo nginx -t; then
  echo "nginx -t 失敗。reload せず、自動で元に戻す…" >&2
  # shellcheck disable=SC2086
  sudo rm -f $PLACED
  sudo cp -a "/etc/nginx.bak-$TS/." /etc/nginx/
  if sudo nginx -t; then
    echo "復旧完了。稼働中の nginx には触れていない（reload していない）。" >&2
  else
    echo "ERROR: 復旧後も nginx -t が失敗。バックアップ /etc/nginx.bak-$TS を確認すること" >&2
  fi
  exit 1
fi

echo "[4/5] reload (not restart)"
sudo systemctl reload nginx

echo "[5/5] smoke check（失敗しても適用自体は完了扱い。結果だけ表示する）"
curl -s -H 'Host: app.example.local'    "http://127.0.0.1:$HTTP_PORT/" | head -3 || echo "WARN: app への curl が失敗"
curl -s -H 'Host: static.example.local' "http://127.0.0.1:$HTTP_PORT/" | head -3 || echo "WARN: static への curl が失敗"
curl -s "http://127.0.0.1:$HTTP_PORT/healthz" || echo "WARN: healthz への curl が失敗"
echo
echo "done. 外から見るには: sudo ufw allow $HTTP_PORT/tcp && sudo ufw allow $TLS_PORT/tcp"
echo "rollback（新規ファイルを消してからバックアップを戻す）:"
echo "  sudo rm -f /etc/nginx/conf.d/00-portfolio-zones.conf /etc/nginx/conf.d/05-portfolio-default.conf /etc/nginx/conf.d/10-static.conf /etc/nginx/conf.d/15-portfolio-backends.conf /etc/nginx/conf.d/20-app.conf /etc/nginx/conf.d/30-tls.conf"
echo "  sudo cp -a /etc/nginx.bak-$TS/. /etc/nginx/ && sudo nginx -t && sudo systemctl reload nginx"
