#!/usr/bin/env bash
# End-to-end check of a deployed stack.
# usage: scripts/smoke-test.sh <domain> [-k]      (-k = accept self-signed/staging certificates)
set -uo pipefail
HOST="${1:?usage: smoke-test.sh <domain> [-k]}"
CURL=(curl -s -o /dev/null -w '%{http_code}' --max-time 10)
[ -n "${2:-}" ] && CURL+=(-k)
fail=0
check() { if [ "$2" = "$3" ]; then echo "PASS  $1"; else echo "FAIL  $1 (expected $2, got $3)"; fail=1; fi; }

check "http -> https redirect"        301 "$(curl -s -o /dev/null -w '%{http_code}' --max-time 10 "http://$HOST/")"
check "https / redirects to login"    302 "$("${CURL[@]}" "https://$HOST/")"
check "login page"                    200 "$("${CURL[@]}" "https://$HOST/login")"
check "health endpoint (db + redis)"  200 "$("${CURL[@]}" "https://$HOST/health")"
check "/metrics not public"           404 "$("${CURL[@]}" "https://$HOST/metrics")"
check "prometheus requires auth"      401 "$("${CURL[@]}" "https://$HOST/prometheus/")"
check "grafana login page"            200 "$("${CURL[@]}" "https://$HOST/grafana/login")"
# TLS 1.1 must be refused
if curl -s -o /dev/null --max-time 10 -k --tls-max 1.1 "https://$HOST/" 2>/dev/null; then
  echo "FAIL  TLS 1.1 accepted"; fail=1; else echo "PASS  TLS 1.1 refused"; fi

if [ "$fail" = 0 ]; then
  echo "ALL OK"
else
  echo "SOME CHECKS FAILED"
  exit 1
fi
