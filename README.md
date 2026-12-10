# Linux Infrastructure Portfolio

インフラエンジニアを目指す学習記録です。LPIC-1（101・102）取得済み。
Mac 上の UTM 仮想マシン（Ubuntu 24.04 LTS, ubuntu-srv）で実機検証しながら進めています。

## 目的

Linux の基本操作からサーバ構築・運用までを、実際に手を動かして検証し、
再現できる形（設定ファイル・検証ログ・CI）で残すこと。

## 学習環境

- OS: Ubuntu 24.04 LTS（UTM 上の VM、aarch64）
- PC: MacBook Air（macOS）から公開鍵 SSH で接続
- 資格: LPIC-1 取得済み / 次の目標は AWS Certified Solutions Architect – Associate

## 主な成果物

- [nginx/](nginx/) — nginx 総合ポートフォリオ（静的配信・リバースプロキシ・負荷分散・TLS・
  セキュリティヘッダ・レート制限・キャッシュ・ログ）。Docker Compose で再現でき、
  GitHub Actions（nginx-ci）が nginx/** の変更時に nginx -t と smoke test 6件を自動検証
- [monitoring/](monitoring/) — Prometheus + Grafana + node-exporter による監視基盤。
- [ansible/](ansible/) — Ansible による構成管理とバックアップ自動化（冪等性・復旧リハーサル検証済み）。
  ダッシュボードで CPU・メモリ・ディスクを可視化（検証ログにスクリーンショットあり）

## 学習内容

- Linux 基本コマンド / ユーザー・グループ・権限管理
- ネットワーク確認、SSH 鍵認証
- Web サーバー構築（nginx、systemd 管理のネイティブ版と Docker 版の両方）
- Docker / Docker Compose、CI（GitHub Actions）
- 監視（Prometheus / Grafana）
- シェルスクリプト、Git 操作

## 今後の予定

- AWS Certified Solutions Architect – Associate の学習準備

