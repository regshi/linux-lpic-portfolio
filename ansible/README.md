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
