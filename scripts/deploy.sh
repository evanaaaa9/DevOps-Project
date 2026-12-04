#!/usr/bin/env bash
# Deploys everything to the current kubectl context. Usage: scripts/deploy.sh [image]
set -euo pipefail
cd "$(dirname "$0")/.."
IMAGE="${1:-devops-mini:local}"
NS=devops-mini

kubectl apply -f k8s/namespace.yaml

# The Grafana password is created in the cluster and never stored in Git.
if ! kubectl -n "$NS" get secret grafana-admin >/dev/null 2>&1; then
  PASSWORD="$(head -c 18 /dev/urandom | base64 | tr -d '/+=')"
  kubectl -n "$NS" create secret generic grafana-admin --from-literal=password="$PASSWORD"
fi

kubectl kustomize k8s | sed "s#image: devops-mini:local#image: ${IMAGE}#" | kubectl apply -f -

if ! kubectl -n "$NS" rollout status deployment/devops-mini --timeout=180s; then
  echo "Rollout failed, rolling back" >&2
  kubectl -n "$NS" rollout undo deployment/devops-mini || true
  exit 1
fi
kubectl -n "$NS" rollout status deployment/prometheus --timeout=240s
kubectl -n "$NS" rollout status deployment/grafana --timeout=240s
kubectl -n "$NS" get pods,svc,hpa
