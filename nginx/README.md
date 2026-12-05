# infra-portfolio
[![nginx-ci](https://github.com/regshi/linux-lpic-portfolio/actions/workflows/nginx-ci.yml/badge.svg)](https://github.com/regshi/linux-lpic-portfolio/actions/workflows/nginx-ci.yml)
実務を想定した nginx 設定のポートフォリオです。静的配信・リバースプロキシ・負荷分散・TLS・レート制限・キャッシュ・セキュリティヘッダーまでを、**再現可能な構成（Docker Compose）** と **検証スクリプト** 付きで公開しています。

> 環境: Ubuntu Server 24.04 LTS (aarch64 / UTM) + nginx 1.27 (Docker) / 検証済み手順は `docs/` 参照

## 何ができる構成か

| # | テーマ | 実装 | ファイル |
|---|--------|------|----------|
| 1 | 静的サイト配信 | `try_files`、カスタムエラーページ、静的アセットの長期キャッシュ | `config/conf.d/10-static.conf` |
| 2 | リバースプロキシ | `proxy_set_header` 一式、タイムアウト、バッファリング、WebSocket | `config/conf.d/20-app.conf`, `config/snippets/proxy-params.conf` |
| 3 | 負荷分散 | upstream `least_conn` + `keepalive`、ヘルスチェック（passive） | `config/conf.d/20-app.conf` |
| 4 | TLS | HTTP→HTTPS リダイレクト、TLS 1.2/1.3、HSTS、推奨 cipher | `config/conf.d/30-tls.conf`, `config/snippets/ssl-params.conf` |
| 5 | セキュリティ | セキュリティヘッダー集約（snippet化）、Basic認証、IP制限、server_tokens off | `config/snippets/security-headers.conf`, `config/conf.d/20-app.conf` |
| 6 | レート制限 | `limit_req_zone` / `limit_conn_zone`、バースト制御 | `config/nginx.conf`, `config/conf.d/20-app.conf` |
| 7 | キャッシュ | `proxy_cache`、静的ファイルの `expires`、gzip | `config/nginx.conf`, `config/conf.d/10-static.conf` |
| 8 | ログ・運用 | vhost別アクセスログ、JSON風ログフォーマット、logrotate例 | `config/nginx.conf`, `config/logrotate/nginx-portfolio` |
| 9 | 検証の自動化 | `nginx -t` + smoke test + GitHub Actions CI | `tests/smoke-test.sh`, `.github/workflows/ci.yml` |

## クイックスタート（Docker Compose）

```bash
# 1. 自己署名証明書と Basic認証ファイルを用意（どちらも .gitignore 対象）
./scripts/gen-selfsigned.sh
docker run --rm httpd:alpine htpasswd -nbB admin 'change-me' > .htpasswd

# 2. 起動
docker compose up -d

# 3. 設定検証
docker compose exec nginx nginx -t

# 4. 疎通確認（自動テスト）
./tests/smoke-test.sh
```

手動確認の例:

```bash
curl -H 'Host: static.example.local' http://127.0.0.1:8080/          # 静的サイト
curl -H 'Host: app.example.local'    http://127.0.0.1:8080/          # プロキシ→LB（app1/app2が交互）
curl -H 'Host: app.example.local'    http://127.0.0.1:8080/healthz   # ヘルスチェック
curl -k https://127.0.0.1:8443/ -H 'Host: app.example.local'         # TLS
curl -I -H 'Host: static.example.local' http://127.0.0.1:8080/       # セキュリティヘッダー確認
```

## Ubuntu ネイティブ環境への適用

UTM 上の Ubuntu Server 24.04 に直接入れる手順は `docs/native-ubuntu.md`。
要点: 適用前に `/etc/nginx` をバックアップ → 設定配置 → `sudo nginx -t` → `systemctl reload nginx`（restart しない）。

## ディレクトリ構成

```
.
├── config/
│   ├── nginx.conf            # メイン設定（worker, ログ, gzip, rate limit zone, cache path）
│   ├── conf.d/               # バーチャルホスト群
│   ├── snippets/             # 共通部品（proxy / ssl / security headers）
│   └── logrotate/
├── html/                     # 静的コンテンツとエラーページ、バックエンド識別ページ
├── scripts/                  # 証明書生成、ネイティブ適用
├── tests/                    # smoke test
├── docs/                     # 設計・運用・トラブルシューティング
└── docker-compose.yml
```

## 設計方針

- **設定は部品化する**: 共通ヘッダーや proxy 設定は snippet に切り、vhost 側は差分だけ書く
- **いきなり reload しない**: 必ず `nginx -t` を通してから reload する運用をスクリプト化
- **デフォルトサーバは落とす**: 未知の Host は `444` で切断し、スキャン耐性を持たせる
- **秘密情報を置かない**: 証明書の秘密鍵・Basic認証の平文は .gitignore 対象。生成手順だけを公開する

## 動作確認環境

- UTM (Apple Silicon) / Ubuntu Server 24.04 LTS (aarch64)
- Docker Compose v2 / nginx 1.27-alpine

## License

MIT
