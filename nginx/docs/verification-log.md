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
