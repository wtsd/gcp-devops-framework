# Serverless Public Scenario (Cloud Run + Cloud SQL Private IP)

**What you get**
- VPC + /28 subnet for Serverless VPC Connector
- Private Service Connect peering for Cloud SQL Private IP
- Cloud SQL (Postgres 15) with private address
- Cloud Run v2 service (public, unauthenticated) connected through the VPC connector
- App env vars for DB connection (host/user/pass/name)

**Outputs**
- `cloud_run_url` – copy into your browser

**Domain & TLS**
- Cloud Run already serves HTTPS on `*.run.app`
- For custom domains, use Cloud Run domain mappings (see `gcloud run domain-mappings` docs) or put an external HTTPS LB in front (advanced).

**Variables**
See `terraform/serverless_public/variables.tf` and `terraform.tfvars.example`

**Security**
- DB has private IP and is not internet-exposed
- Cloud Run is public; add IAM policy if you want private (remove the `allUsers` invoker) or put behind IAP

**Typical next steps**
- Swap `container_image` with your app image
- Store secrets in Secret Manager and mount via Cloud Run
