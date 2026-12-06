# monitoring - Prometheus + Grafana

ubuntu-srv のリソース監視スタック。node-exporter が測り、
Prometheus が時系列で保存し、Grafana が可視化する。

## 構成

| サービス | 役割 | 公開ポート |
| --- | --- | --- |
| node-exporter | CPU/メモリ/ディスク等のメトリクス公開 | 9100 |
| Prometheus | 15秒間隔で scrape し保存（保持7日） | 9091 |
| Grafana | ダッシュボード表示 | 3000 |

Prometheus の公開ポートが 9091 なのは、9090 を Cockpit
（Web コンソール）が使用中のため。コンテナ内は 9090 のまま。

## 起動

```bash
cp .env.example .env
# .env の GRAFANA_ADMIN_PASSWORD を変更する（.env は commit しない）
docker compose up -d
```

- Grafana: http://<host>:3000 （admin / .env のパスワード）
- Prometheus: http://<host>:9091
- node-exporter: http://<host>:9100/metrics

Grafana のデータソース（Prometheus）は provisioning で自動登録される。
ダッシュボードは Dashboards > New > Import で ID 1860
（Node Exporter Full）をインポートする。

## 検証

実機での検証結果は docs/verification-log.md を参照。
