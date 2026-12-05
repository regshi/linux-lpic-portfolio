# HTTPS について

- 検証環境: `scripts/gen-selfsigned.sh` の自己署名証明書（ブラウザ警告が出るのは正常）
- 本番想定: Let's Encrypt（`certbot --nginx`）で取得し、自動更新は `certbot.timer` が担う
- 有効化の注意: `30-tls.conf` の HTTP リダイレクトと `20-app.conf` の `listen 80` は
  同一 server_name で重複するため、TLS を本番化するときは 20-app 側の 80 を外す
- HSTS は証明書が安定してから有効化する（付け外しの影響が大きいため）

## HTTP→HTTPS リダイレクトを有効化するとき

`20-app.conf` の `listen 80;` を外し、代わりに以下を追加する:

```nginx
server {
    listen       80;
    server_name  app.example.local;
    return  301 https://$host$request_uri;
}
```
