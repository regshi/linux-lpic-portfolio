# Ubuntu ネイティブ環境への適用手順（UTM / Ubuntu Server 24.04）

前提: SSH 公開鍵認証で `ubuntu-srv` に接続済み、nginx インストール済み。

```bash
nginx -v
sudo systemctl is-active nginx
```

## 手順

1. リポジトリを配置: `git clone <このリポジトリ> ~/infra-portfolio`
2. 証明書生成（検証用）: `./scripts/gen-selfsigned.sh`
3. Basic認証ファイル作成: `sudo apt install -y apache2-utils && htpasswd -c .htpasswd <user>`
4. 適用: `./scripts/deploy-native.sh`
   - 内部で `/etc/nginx` のバックアップ → 配置 → `nginx -t` → `reload` を順に行う
5. 確認: `curl -H 'Host: static.example.local' http://127.0.0.1/` など

## Docker版との差分

| 項目 | Docker版 | ネイティブ版 |
|------|----------|--------------|
| user | `nginx` | `www-data`（Ubuntuのデフォルト） |
| upstream 先 | `app1:80` / `app2:80`（サービス名） | `127.0.0.1:3000` 等、実アプリの待受に変更 |
| 設定 include | `conf.d/*.conf` を直接読む | Ubuntu標準も同じ。zone定義（limit_req_zone 等）は `nginx.conf` の http{} に必要 |

## ロールバック

`deploy-native.sh` の出力に表示されるバックアップを戻し、`nginx -t` → `reload`。
