# 実機検証ログ（2026-12-06）

## 環境
- ホスト: ubuntu-srv（UTM / Apple Silicon）
- OS: Ubuntu 24.04.5 LTS / aarch64 / kernel 6.8.0-155-generic
- 対象コミット: 80314af "feat: add nginx portfolio"

## 手順と結果
1. GitHub に ubuntu-srv の SSH 公開鍵を登録し、SSH 経由で clone
2. ./scripts/gen-selfsigned.sh で自己署名証明書を生成（certs/server.crt, server.key）
3. docker グループに user を追加し、.htpasswd を作成（htpasswd -nB admin）
4. docker compose up -d で3コンテナ起動（portfolio-nginx / app1 / app2、8080->80, 8443->443）
5. docker compose exec nginx nginx -t → syntax is ok / test is successful
6. ./tests/smoke-test.sh → PASS=6 FAIL=0
   （healthz / static 200 / static 404 / app proxy 200 / unknown host / security header nosniff）
7. curl（Host: app.example.local）→ "backend: app2" の応答を確認（least_conn の振り分け動作）

## CI（GitHub Actions）による自動検証
- ワークフローをリポジトリ直下の `.github/workflows/nginx-ci.yml` に配置（2026-12-06）
- 初回実行: nginx-ci #1 成功（対象コミット c46ea8f、実行時間 約20秒）
- 内容: checkout → 自己署名証明書の生成 → ダミー .htpasswd 作成 → docker compose up → nginx -t → smoke test
- 以後、nginx/** への push と Pull Request のたびに自動で再検証される

## スクリーンショット

GitHub Actions（nginx-ci）初回実行の成功:

![nginx-ci first success](images/nginx-ci.png)

## 追加検証（2026-12-09）

未確認だったテーマを実機で確認した。

- 6 レート制限: 50並行リクエストで 200×21 / 503×29。limit_req の既定応答が 503 だったため
  `limit_req_status 429;` を追加し、200×21 / 429×29 を確認（94f7a43）
- 7 キャッシュ: X-Cache-Status が EXPIRED → HIT になることを確認
- 8 ログ: JSON アクセスログに 429 と HEAD リクエストが記録されることを確認
- 5 セキュリティ: X-Content-Type-Options / X-Frame-Options / Referrer-Policy を応答で確認
- 4 TLS: 自己署名証明書の警告画面を確認し、突破後に backend 応答を表示
- 修正: app1/app2 に restart: unless-stopped が無く、VM再起動時に nginx だけ復帰して
  再起動ループになっていたため追加（3255ccb、nginx-ci #4 緑）

自己署名証明書の警告画面:

![tls warning](images/tls-warning.png)

## ネイティブ nginx 適用（2026-12-09）

scripts/deploy-native-fixed.sh をドライラン確認後に --apply で適用。
ネイティブ nginx 1.24.0（systemd管理）が :8082（HTTP）/ :8444（TLS）で待ち受け、
backend 代用は 127.0.0.1:3001 / 3002。ufw で 8082 / 8444 を許可。
static / healthz / TLS（backend応答）と、Mac からの到達を確認。
