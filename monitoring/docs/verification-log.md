# 検証ログ: monitoring（Prometheus + Grafana）

- 日時: 2026-12-07
- 環境: ubuntu-srv（Ubuntu 24.04.5 LTS, aarch64, UTM）/ Docker Compose

## 手順と結果

1. ポート確認: 3000/9100 は空き、9090 は Cockpit が使用中のため
   Prometheus の公開ポートを 9091 に変更した。
2. 設定ファイル作成: docker-compose.yml、prometheus/prometheus.yml、
   Grafana datasource provisioning、.env.example。
   Grafana 管理者パスワードは .env に置き、git check-ignore で
   .env が無視されることを確認した（ルート .gitignore のルール）。
3. docker compose up -d: 3コンテナとも Up
   （3000 / 9091->9090 / 9100）。
4. node-exporter の /metrics で node_cpu_seconds_total 等を確認。
5. Prometheus の up クエリで job=node / job=prometheus ともに値 1。
6. Grafana にログインし、ダッシュボード ID 1860
   （Node Exporter Full）をインポート。表示値の例:
   CPU Busy 1.5%、RAM Used 28.0%、SWAP 0.0%、Root FS 52.6%、
   CPU 4コア、RAM 2 GiB、RootFS 30 GiB。

## 結論

測る（node-exporter）→ 貯める（Prometheus）→ 見せる（Grafana）の
監視チェーンが実機で動作することを確認した。

## スクリーンショット

Grafana ダッシュボード（Node Exporter Full、Last 15 minutes）:


![Grafana dashboard](images/grafana-dashboard.png)
