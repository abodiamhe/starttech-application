# starttech-application

React frontend and Go API for StartTech, plus the Kubernetes manifests and CI/CD pipelines that
deploy them. Infrastructure is in
[`starttech-infra`](https://github.com/abodiamhe/starttech-infra).

Live app: https://d3qye1zegm5w5q.cloudfront.net

## Layout

```
frontend/   Vite + React (TypeScript). Builds to dist/
backend/    Go (Gin) API. main.go, Dockerfile
k8s/        deployment.yaml, service.yaml, ingress.yaml
scripts/    deploy-frontend.sh, deploy-backend.sh, health-check.sh, rollback.sh
.github/    frontend-ci-cd.yml, backend-ci-cd.yml
```

## How requests flow

The browser loads the React app from CloudFront (S3). The frontend calls the API with the relative
base URL `/api/v1`, which CloudFront forwards to the ALB and then to the pods on port 8080. Because
everything is on one HTTPS origin, there is no mixed-content or CORS problem.

## API

All routes are under `/api/v1`: `/auth/*`, `/tasks`, `/users/me`, `/health`.
`GET /health` and `GET /ping` at the root are used by Kubernetes probes
(`/ping` = liveness, no dependencies; `/health` = readiness, checks MongoDB and Redis).

## Configuration (environment variables)

| Variable | Purpose |
|---|---|
| `MONGO_URI` | MongoDB Atlas connection string (Kubernetes Secret) |
| `JWT_SECRET_KEY` | Token signing key (Kubernetes Secret) |
| `REDIS_HOST` (+ optional `REDIS_PORT`) | ElastiCache address |
| `ENABLE_CACHE` | `true` to use Redis |
| `ALLOWED_ORIGINS`, `COOKIE_DOMAINS`, `SECURE_COOKIE` | Must match the CloudFront domain |
| `LOG_FORMAT`, `LOG_LEVEL` | Logs are JSON on stdout by default |

Secrets are never committed. They are created once in the cluster:
`kubectl create secret generic backend-secrets --from-literal=MONGO_URI=... --from-literal=JWT_SECRET_KEY=...`
(this must be repeated if the cluster is rebuilt). Atlas Network Access must allow the NAT gateway IP.

## CI/CD

Both pipelines authenticate to AWS with GitHub OIDC (variables: `AWS_ROLE_ARN`, `S3_BUCKET`,
`CLOUDFRONT_DISTRIBUTION_ID`, `CLOUDFRONT_DOMAIN`).

- **Frontend** (`frontend/**`): `npm ci`, `npm audit`, `npm run build`, `aws s3 sync`, CloudFront invalidation.
- **Backend** (`backend/**`, `k8s/**`): `go test ./...`, build image tagged with the git SHA, Trivy
  scan (fails on CRITICAL), push to ECR, update the image in `k8s/deployment.yaml`,
  `aws eks update-kubeconfig`, `kubectl apply -f k8s/`, `kubectl rollout status deployment/backend-api`.
  If the rollout fails, the pipeline runs `kubectl rollout undo`.

## Kubernetes

2 replicas, rolling updates (`maxSurge: 1`, `maxUnavailable: 0`), non-root container, resource
requests and limits, liveness and readiness probes. The Service is a ClusterIP on port 8080; the
Ingress (`alb` class) creates the internet-facing ALB with `target-type: ip`.

## Scripts

`deploy-frontend.sh`, `deploy-backend.sh` (manual deploys), `health-check.sh <cloudfront-url>`
(API and SPA-fallback checks), `rollback.sh` (`kubectl rollout undo`).

## Local development

Run MongoDB as a replica set (the API uses transactions) and Redis, start the API with
`go run .` in `backend/`, then `npm run dev` in `frontend/`. Vite proxies `/api` to
`127.0.0.1:8080`.

## Design notes and trade-offs

- **Status codes:** CloudFront rewrites 403/404 to `index.html` for the whole distribution, which
  would hide API errors. "Not found" responses for todos therefore return 422, and a missing
  authenticated user returns 401.
- **CORS:** a wrong `ALLOWED_ORIGINS` produces a 403 that CloudFront also rewrites, so a "successful"
  HTML response from an API call usually means that setting is wrong.
- The ALB is open to the internet and could be restricted to CloudFront in production.
- The application pipeline role has cluster-admin access; production would scope it to a namespace.