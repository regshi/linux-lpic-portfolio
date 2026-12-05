#!/usr/bin/env bash
# 疎通確認: ステータスコード / ヘッダー / LB の最低限を自動で見る
set -u
BASE="http://127.0.0.1:8080"
PASS=0; FAIL=0
check() { # name expected actual
  if [[ "$2" == "$3" ]]; then echo "PASS: $1"; PASS=$((PASS+1));
  else echo "FAIL: $1 (expected=$2 actual=$3)"; FAIL=$((FAIL+1)); fi
}

code() { curl -s -o /dev/null -w '%{http_code}' -H "Host: $1" "$BASE$2"; }

check "healthz"        200 "$(code _ /healthz)"
check "static 200"     200 "$(code static.example.local /)"
check "static 404"     404 "$(code static.example.local /no-such-page)"
check "app proxy 200"  200 "$(code app.example.local /)"
check "unknown host"   000 "$(code unknown.example / || true)"

HDR=$(curl -sI -H 'Host: static.example.local' "$BASE/" | grep -ci 'X-Content-Type-Options: nosniff' || true)
check "security header nosniff" 1 "$HDR"

echo "--- result: PASS=$PASS FAIL=$FAIL"
[[ $FAIL -eq 0 ]]
