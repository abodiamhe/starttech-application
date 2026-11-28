#!/usr/bin/env bash
# Manual backend deploy. Usage: ./scripts/deploy-backend.sh
set -euo pipefail
REGION="${AWS_REGION:-eu-west-1}"
ACCOUNT_ID="$(aws sts get-caller-identity --query Account --output text)"
ECR="${ACCOUNT_ID}.dkr.ecr.${REGION}.amazonaws.com"
IMAGE="${ECR}/starttech-backend-api:$(git rev-parse --short HEAD)"
ROOT="$(cd "$(dirname "$0")/.." && pwd)"

aws ecr get-login-password --region "$REGION" | docker login --username AWS --password-stdin "$ECR"
docker build --platform linux/amd64 -t "$IMAGE" "$ROOT/backend"
docker push "$IMAGE"

aws eks update-kubeconfig --name starttech-cluster --region "$REGION"
# Substitute the tag on the fly without editing the file in git
sed -E "s|^( *image:).*|\1 ${IMAGE}|" "$ROOT/k8s/deployment.yaml" | kubectl apply -f -
kubectl apply -f "$ROOT/k8s/service.yaml" -f "$ROOT/k8s/ingress.yaml"
kubectl rollout status deployment/backend-api --timeout=300s