# Implementation runbook

Region: London (`eu-west-2`). 


## 1. Network foundation

Created two VPCs with DNS resolution and DNS hostnames enabled: application VPC `10.0.0.0/16` and database VPC `10.1.0.0/16`. Distributed six subnets across `eu-west-2a` and `eu-west-2b`.

| Subnet | AZ A | AZ B |
|---|---|---|
| Public | 10.0.1.0/24 | 10.0.2.0/24 |
| Application | 10.0.3.0/24 | 10.0.4.0/24 |
| Database | 10.1.1.0/24 | 10.1.2.0/24 |

Created custom route tables, associated explicitly, attached an Internet Gateway to the application VPC only, and created a same-region VPC peering connection. Added specific subnet routes in both directions. Created two public NAT gateways, each with an Elastic IP, and splited the app routing by AZ. 

| Route table | Destination | Target |
|---|---|---|
| Public | 0.0.0.0/0 | Internet Gateway |
| App A | 0.0.0.0/0 | NAT A |
| App B | 0.0.0.0/0 | NAT B |
| Both app tables | 10.1.1.0/24, 10.1.2.0/24 | Peering |
| Database | 10.0.3.0/24, 10.0.4.0/24 | Peering |
| Both app tables | Regional S3 prefix list | S3 gateway endpoint |



## 2. Security boundaries and service access

| Security group | Inbound | Outbound design |
|---|---|---|
| ALB | TCP 443 from IPv4 internet | TCP 80 to application SG |
| Application | TCP 80 from ALB SG | TCP 5432 to DB SG; TCP 443 to endpoint SG and S3 prefix list; broad HTTPS for installation dependencies |
| Database | TCP 5432 from application SG across same-region peering | No initiated outbound requirement |
| Interface endpoints | TCP 443 from application SG | No initiated outbound requirement |


Created `wp-app-ec2-role`, attached `AmazonSSMManagedInstanceCore`, and used the corresponding instance profile. Created SSM and SSM Messages interface endpoints with private DNS in both application subnets, attaching the endpoint SG. Created the regional S3 gateway endpoint on both app route tables. 

## 3. Compute

Launched two Amazon Linux 2023 `t3.micro` instances, `wp-app-ec2-1` and `wp-app-ec2-2`. Selected the application SG and IAM instance profile; required IMDSv2. Bootstrap Apache using the example [user-data script](../scripts/ec2-user-data.sh). Connected via Systems Manager Session Manager and confirmed:

```sh
whoami
hostname
sudo systemctl status httpd
curl http://localhost
```

## 4. RDS PostgreSQL

Created a DB subnet group using the two database subnets, then launch standard RDS PostgreSQL (not Aurora) with the database SG and public accessibility disabled. The final console showed:

| Setting | Observed value |
|---|---|
| Instance | db.t3.micro |
| Engine | PostgreSQL 18.3 |
| Multi-AZ | Yes; primary eu-west-2b, secondary eu-west-2a |
| At-rest encryption | Enabled, AWS-managed RDS KMS key |
| Storage | io2, 100 GiB, 3,000 IOPS |
| Credentials | AWS Secrets Manager managed master password |
| Deletion protection | Enabled during the lab |
| Monitoring | Database Insights Standard, PostgreSQL log export |


From each instance I installed the client, obtain the AWS RDS CA bundle and connected to the default database. 

```sh
sudo dnf install -y postgresql15
psql --version
curl -fLo "$HOME/global-bundle.pem" https://truststore.pki.rds.amazonaws.com/global/global-bundle.pem
psql "host=<RDS_ENDPOINT> port=5432 dbname=postgres user=<DB_ADMIN> sslmode=verify-full sslrootcert=$HOME/global-bundle.pem" -W
```

Entered the password from Secrets Manager when prompted. Created the logical database:

```sql
CREATE DATABASE healthcaredb;
```

In psql I ran `\c healthcaredb`, then `SELECT current_database(), current_user, inet_server_addr();` and `\conninfo`. From the second EC2 instance connected directly to `healthcaredb`. 

## 5. Target group and S3

Created `wp-app-tg` (instance targets, HTTP port 80, IPv4, HTTP/1.1), registered both instances and used health path `/`, success code 200, 30-second interval, 5-second timeout, healthy threshold 5, unhealthy threshold 2. 

Created a private S3 bucket in London. Uploaded the [synthetic report](../sample-report.txt). Attached a custom bucket-scoped read-only policy to the EC2 role (see [policy example](../policies/s3-read-only.json)). 

```sh
aws s3 ls s3://<BUCKET>/ --region eu-west-2
aws s3 cp s3://<BUCKET>/sample-report.txt /tmp/sample-report.txt --region eu-west-2
cat /tmp/sample-report.txt
```


## 6. HTTPS and recovery

Requested an ACM public certificate for a project subdomain (e.g. `healthcare.example.com`) in eu-west-2, validated using the DNS CNAME in the existing public hosted zone, and waited for Issue. Created an internet-facing IPv4 ALB in the application VPC's two public subnets, associated the ALB SG, added HTTPS 443 with the ACM certificate and forward to `wp-app-tg`. The selected policy was `ELBSecurityPolicy-TLS13-1-2-Res-PQ-2025-09`. The target connection was HTTP, not end-to-end TLS.

Created an A alias record in Route 53 for the subdomain pointing to the ALB. Waited for both targets to become healthy; used HTTPS in a browser and refreshed to observe responses from both backends. See [validation results](validation-and-troubleshooting.md) for the controlled failure and recovery test. 
