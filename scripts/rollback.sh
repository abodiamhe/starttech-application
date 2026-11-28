#!/usr/bin/env bash
# Roll the backend back to the previous revision.
set -euo pipefail
kubectl rollout undo deployment/backend-api
kubectl rollout status deployment/backend-api --timeout=300s
kubectl get pods -l app=backend-api