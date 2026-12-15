# Deploying Care Pulse — ECR + Rancher flow

Rancher manages standard Kubernetes YAML; nothing here is Rancher-specific, so the same manifests work with kubectl, ArgoCD or any GitOps tool.

## 1. Build and push images to Amazon ECR

```bash
export AWS_ACCOUNT_ID=...
export AWS_REGION=us-east-1
export ECR_API=care-pulse-api
export ECR_WEB=care-pulse-web

bash deploy/ecr-push.sh          # builds both images, tags :sha and :latest, pushes to ECR
```

The script uses the AWS CLI credential chain (SSO, SSO session, or instance role) — never embedded keys.

## 2. Rancher deployment

1. In Rancher, import the target cluster and create the `care-pulse` namespace.
2. Apply the manifests: `kubectl apply -f deploy/k8s/care-pulse.yaml` (or paste them into Rancher's YAML editor — they are plain K8s).
3. Create the secrets before first rollout (Rancher → namespace → Secrets, or `kubectl create secret`):
   - `care-pulse-api-secrets`: `DATABASE_URL`, `SECRET_KEY_BASE`, `S3_BUCKET`, `SQS_QUEUE_URL`, `KAFKA_BROKERS`, optional `SQS_ENDPOINT_URL`/`S3_ENDPOINT_URL` (LocalStack).
   - The manifests reference secrets via `secretKeyRef` — no secret material is ever committed.
4. Rancher workloads: `care-pulse-api` (2 replicas, HPA to 6 on 70% CPU) and `care-pulse-web` (2 replicas).
5. Health: `/healthz` powers both `livenessProbe` and `readinessProbe`.

## 3. IAM least privilege (per task role)

| Task | Permissions |
| --- | --- |
| `care-pulse-api` | `sqs:SendMessage`, `sqs:GetQueueAttributes` on the care-reports queue; `s3:PutObject`/`s3:GetObject` on `care-pulse-reports/*`; Kafka via cluster auth (no AWS perms) |
| `care-pulse-report-worker` (if split later) | `sqs:ReceiveMessage`, `sqs:DeleteMessage`, `sqs:ChangeMessageVisibility`; `s3:PutObject`/`s3:GetObject` on the reports bucket |

Attach roles via IRSA (EKS) or Rancher's cloud-credential integration — no long-lived keys in pods.

## 4. Release flow

- CI builds and validates on every push (`.github/workflows/ci.yml`).
- Images are tagged with the commit SHA; deployments pin `image: <sha>` for rollback-ability (change the tag to roll back).
- Migrations run in the API start command (`mix ecto.migrate`) — keep one API pod running migrations at a time (default 1 initial scale-up), or run them as a Rancher job before rollout.
