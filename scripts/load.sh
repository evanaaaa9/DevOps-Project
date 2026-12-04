#!/usr/bin/env bash
# Sends traffic. Usage: scripts/load.sh [normal|errors|cpu] [seconds]
# First run: kubectl -n devops-mini port-forward svc/devops-mini 8000:80
set -euo pipefail
MODE="${1:-normal}"
END=$((SECONDS + ${2:-180}))
URL="${URL:-http://localhost:8000}"
case "$MODE" in
  normal) PATHS=(/ /version) ;;
  errors) PATHS=(/ /error) ;;
  cpu)    PATHS=(/work /work /work /work /work /work) ;;
  *) echo "mode must be normal, errors or cpu" >&2; exit 1 ;;
esac
while [ $SECONDS -lt $END ]; do
  for p in "${PATHS[@]}"; do curl -s -o /dev/null "$URL$p" & done
  wait
  sleep 0.1
done
