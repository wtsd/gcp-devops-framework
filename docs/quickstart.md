# Quick Start (GCP DevOps Framework)

## Prereqs
- GCP project and billing enabled
- Roles: Project Editor or least-privileged set for Compute, Cloud Run, Cloud SQL, Service Networking, VPC Access
- `gcloud` authenticated (`gcloud auth login` and `gcloud config set project YOUR_PROJECT`)
- Terraform >= 1.5 (or use the Docker image we provide)

## Local usage
```bash
python -m venv .venv && source .venv/bin/activate
pip install -r requirements.txt
```

### Choose a scenario

**Serverless public (Cloud Run + Cloud SQL private IP):**
```bash
cd terraform/serverless_public
cp terraform.tfvars.example terraform.tfvars
# Edit project_id, region, db_password, etc.
terraform init
terraform apply -auto-approve
terraform output -json
```

**Private MIG (GCE + HTTPS LB + Cloud SQL private IP):**
```bash
cd terraform/private_mig
cp terraform.tfvars.example terraform.tfvars
# Edit project_id, region, zones, db_password, etc.
terraform init
terraform apply -auto-approve
terraform output -json
```

## Python CLI wrapper
From repo root:
```bash
python cli.py init --scenario serverless_public --var-file terraform/serverless_public/terraform.tfvars
python cli.py deploy --scenario serverless_public --var-file terraform/serverless_public/terraform.tfvars
python cli.py outputs --scenario serverless_public
python cli.py destroy --scenario serverless_public
```

## Docker workflow
```bash
docker build -t gcp-devops-framework .
# Mount your gcloud config for auth
make init SCENARIO=private_mig VARS=terraform/private_mig/terraform.tfvars
make deploy SCENARIO=private_mig VARS=terraform/private_mig/terraform.tfvars
make outputs SCENARIO=private_mig
make destroy SCENARIO=private_mig
```

> ⚠ Costs: Load balancer, Cloud SQL, NAT, and compute incur charges. Destroy when done.
