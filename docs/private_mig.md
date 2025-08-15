# Private MIG Scenario (HTTPS LB + Compute Engine + Cloud SQL Private IP)

**What you get**
- Custom VPC with two subnets
- Cloud Router + NAT (instances have no external IP)
- Two zonal MIGs running NGINX (simple landing page)
- Global external HTTP LB (always), optional **managed HTTPS** when `domain_name` is set
- Cloud SQL (Postgres 15) with **private IP** (Service Networking)
- Firewall permitting only LB/health-check sources to port 80

**Outputs**
- `lb_ip` and `http_url`
- `db_private_ip`

**TLS & DNS (optional)**
- Set `domain_name = "app.example.com"` in `terraform.tfvars` to create a managed cert and HTTPS forwarding rule
- Create an **A** record in your DNS provider pointing `app.example.com` to `lb_ip`
- Certificate may take some minutes to become **ACTIVE**

**Security**
- Backends have no external IPs
- Only Google LB/HC source ranges can hit port 80
- Add SSH only from your IP if needed (extra firewall rule)

**Scaling**
- Adjust `desired_size`
- Switch to `regional_instance_group_manager` for per-zone autoscaling if desired
