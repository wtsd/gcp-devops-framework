# CI/CD (GitHub Actions)

We include `.github/workflows/deploy.yml` with **Workload Identity Federation**.

**Required repo secrets**
- `GCP_WORKLOAD_IDENTITY_PROVIDER` – resource name of your WIF provider
- `GCP_SERVICE_ACCOUNT` – service account email with Terraform permissions
- `GCP_PROJECT_ID` – target project
- `DB_PASSWORD` – Cloud SQL user password

**Optional repo vars**
- `GCP_REGION`, `GCP_ZONES`

**Switch scenario**
- Set workflow env `SCENARIO` to `serverless_public` or `private_mig`

**Outputs**
- `terraform output -json` is shown at the end
