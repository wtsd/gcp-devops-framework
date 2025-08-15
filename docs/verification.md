# Verification Guide (gcloud & curl)

## Cloud Run (serverless_public)
```bash
gcloud run services list --region REGION
# open the URL
```

## Cloud SQL
```bash
gcloud sql instances list
gcloud sql instances describe <instance-name> --format="value(ipAddresses)"
# For private IP, connect from Cloud Run or a VM/container in the VPC
```

## Load Balancer (private_mig)
```bash
gcloud compute forwarding-rules list --global
gcloud compute addresses list --global
gcloud compute backend-services list
gcloud compute backend-services get-health <backend-name> --global
```

## Instance Groups
```bash
gcloud compute instance-groups managed list
gcloud compute instance-groups managed list-instances private-mig-mig-a --zone us-east1-b
```

## Firewall
```bash
gcloud compute firewall-rules list --filter="name~allow-lb-hc"
```

## Curl test
```bash
curl http://<LB_IP>/
```
