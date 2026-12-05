# 運用メモ

| 操作 | コマンド |
|------|----------|
| 設定検証 | `sudo nginx -t` |
| 反映（無停止） | `sudo systemctl reload nginx` |
| 状態確認 | `systemctl status nginx` / `ss -tlnp \| grep -E ':(80\|443)'` |
| アクセスログ | `tail -f /var/log/nginx/app.access.log` |
| エラーログ | `tail -f /var/log/nginx/error.log` |
| キャッシュ確認 | レスポンスヘッダー `X-Cache-Status`（HIT/MISS） |

## よくある詰まり

- `nginx -t` で `zone "req_limit" is already bound` → zone 定義の二重 include
- `emerg: host not found in upstream` → Docker のサービス名解決が起動順で失敗。`depends_on` と再起動で解消
- 502 Bad Gateway → upstream 側が落ちている。先に `curl http://app1/` 相当で切り分ける
- add_header が付かない → location 内に add_header があると親の指定が継承されない。snippet を location 側にも include する
