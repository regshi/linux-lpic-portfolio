# Ansible

Mac（コントロールノード）から ubuntu-srv を SSH 経由で構成管理する。

## 構成
- inventory.ini: 対象サーバ一覧
- playbook.yml: あるべき姿の宣言（パッケージ・サービス・ファイル）

## 実行
ansible-playbook -i ansible/inventory.ini ansible/playbook.yml --ask-become-pass

## 検証（2026-12-09）
- ansible ping で pong を確認（要: 公開鍵認証）
- 1回目: ok=4 changed=1（マーカーファイル作成）
- 2回目: ok=4 changed=0（冪等性を確認）

## バックアップ自動化（2026-12-11）
- playbook に3タスク追加: ~/backups 作成、backup-config.sh 配置、cron 登録（毎日03:30）
- 対象は /etc/nginx、*.key / .env / .htpasswd は除外、7日保持
- ドライラン changed=3 → 本実行 changed=3 → 2回目 changed=0
- 手動実行で tar.gz 生成、中身に秘密情報なしを確認
- /tmp への復旧リハーサルで設定ファイルが読めることを確認
- 保存先は同一VM内のため、VM喪失への備えではなく手順と復旧の証明
