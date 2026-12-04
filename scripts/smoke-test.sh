#!/usr/bin/env bash
# Checks the running deployment. Usage: scripts/smoke-test.sh [expected-version]
set -euo pipefail
NS=devops-mini
EXPECTED="${1:-}"

kubectl -n "$NS" port-forward svc/devops-mini 18000:80 >/dev/null & APP_PF=$!
kubectl -n "$NS" port-forward svc/prometheus 19090:9090 >/dev/null & PROM_PF=$!
trap 'kill $APP_PF $PROM_PF 2>/dev/null || true' EXIT

curl -sf --retry 10 --retry-delay 2 --retry-all-errors http://localhost:18000/health
curl -sf http://localhost:18000/
VERSION_BODY="$(curl -sf http://localhost:18000/version)"
if [ -n "$EXPECTED" ]; then
  grep -q "$EXPECTED" <<<"$VERSION_BODY" || { echo "Wrong version: $VERSION_BODY" >&2; exit 1; }
fi

# Prometheus must discover and scrape the application pods.
for _ in $(seq 1 30); do
  RESULT="$(curl -sfG http://localhost:19090/api/v1/query --data-urlencode 'query=sum(up{job="devops-mini"}) >= 2' || true)"
  if grep -q '"value"' <<<"$RESULT"; then
    echo "Smoke test passed: app is healthy and Prometheus is scraping it"
    exit 0
  fi
  sleep 5
done
echo "Prometheus is not scraping the app" >&2
exit 1
