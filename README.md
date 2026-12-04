# Secure Multi-VPC AWS Infrastructure

**Project:** Production-oriented three-tier healthcare platform infrastructure  
**Region:** Europe (London), `eu-west-2`    


## Engineering overview

I designed and provisioned a secure AWS network architecture that separates application and database workloads into independent VPCs, enables private cross-VPC communication (peering) and provides controlled access to AWS services.
The architecture uses two Availability Zones and incorporates private application and database subnets, security-group references and managed administrative access. An internet-facing HTTPS Application Load Balancer serves as the public entry point.
I deployed a static Apache webpage to demonstrate application availability and independently validated PostgreSQL connectivity and Amazon S3 access using command-line clients.

**Portfolio documentation:** 
[Implementation runbook](docs/implementation-runbook.md) · 
[Validation and troubleshooting](docs/validation-and-troubleshooting.md) ·
 [Cleanup record](docs/cleanup.md) · 


## Architecture Diagram

![AWS Healthcare Infrastructure](architecture/healthcare-architecture.png)

 
## Network addressing

| Tier | VPC | AZ A CIDR | AZ B CIDR |
|---|---|---|---|
| Public ingress / NAT | A | `10.0.1.0/24` | `10.0.2.0/24` |
| Private application | A | `10.0.3.0/24` | `10.0.4.0/24` |
| Private database | B (`10.1.0.0/16`) | `10.1.1.0/24` | `10.1.2.0/24` |

## Implementation and evidence

### 1. VPCs and subnet design

Provisioned two VPCs with non-overlapping address spaces and DNS enabled. Created six subnets across `eu-west-2a` and `eu-west-2b`.

- [VPC B details](screenshots/01-vpc-b-details.png)
- [VPC A details](screenshots/02-vpc-a-details.png)
- [Six available subnets](screenshots/03-six-subnets.png)
- [CIDR and AZ allocation](screenshots/04-subnet-cidrs-and-azs.png)

### 2. Route tables and public ingress routing

- [Private database associations](screenshots/05-database-route-table-associations.png)
- [Public subnet associations](screenshots/06-public-route-table-associations.png)
- [Initial private application associations](screenshots/07-application-route-table-associations.png)
- [Public Internet Gateway route](screenshots/08-public-internet-gateway-route.png)

### 3. VPC Peering

Established a VPC peering connection between the Application and Database VPCs within the same AWS Region. Configured bidirectional routing between the private application and database subnets to enable private communication. The public subnet route table was intentionally excluded from database peering routes to maintain network isolation.

- [Active peering](screenshots/09-vpc-peering-active.png)
- [Application routes](screenshots/10-application-peering-routes.png)
- [Database return routes](screenshots/11-database-return-routes.png)

### 4. Workload security groups

Configured security groups to enforce controlled communication between the load balancer, application servers and database. The ALB accepts inbound HTTPS traffic, application servers accept HTTP traffic from the ALB security group, and the database permits PostgreSQL connections from the application security group. Stateful security groups automatically permit response traffic. Administrative access is managed through AWS Systems Manager Session Manager without exposing inbound SSH.
- [ALB inbound](screenshots/12-alb-inbound-rule.png)
- [Application inbound](screenshots/13-application-inbound-rule.png)
- [Database inbound](screenshots/14-database-inbound-rule.png)
- [ALB outbound](screenshots/15-alb-outbound-rule.png)
- [Application database outbound](screenshots/16-application-database-outbound.png)

### 5. Private administration

Created an EC2 instance role with `AmazonSSMManagedInstanceCore`, a dedicated endpoint security group and two interface endpoints across two AZs with private DNS enabled. Both application instances were later accessed using Session Manager without public IPs or SSH keys.

- [IAM role](screenshots/17-ec2-ssm-iam-role.png)
- [Endpoint inbound rule](screenshots/18-interface-endpoint-inbound.png)
- [Application SSM outbound](screenshots/19-application-ssm-outbound.png)
- [SSM endpoint](screenshots/20-ssm-interface-endpoint.png)
- [SSM Messages endpoint](screenshots/21-ssm-messages-interface-endpoint.png)

### 6. Resilient outbound connectivity

Deployed a NAT Gateway in each Availability Zone and configured independent application route tables to provide resilient outbound internet connectivity. Each private application subnet uses its local NAT Gateway while retaining the VPC peering routes required for private database communication. Database subnets remain isolated from the internet.

- [NAT A](screenshots/22-nat-gateway-a.png)
- [Application routes AZ A](screenshots/23-app-route-table-az-a.png)
- [Application routes AZ B](screenshots/24-app-route-table-az-b.png)
- [NAT A additional capture](screenshots/25-nat-gateway-a-detail.png)
- [NAT B](screenshots/26-nat-gateway-b.png)

### 7. S3 private service routing

Created an S3 gateway endpoint and associated both private application route tables. The managed prefix-list route takes precedence over the default NAT route for matching S3 traffic. Object access and NAT-independent connectivity were subsequently tested in phase 11.

- [Gateway endpoint associations](screenshots/27-s3-gateway-endpoint.png)
- [Application outbound rules](screenshots/28-s3-application-outbound-rules.png)
- [AZ A route table](screenshots/29-s3-route-table-az-a.png)
- [AZ A route table additional capture](screenshots/30-s3-route-table-az-a-browser.png)
- [AZ A detailed routes](screenshots/31-s3-route-table-az-a-detail.png)
- [AZ B routes](screenshots/32-s3-route-table-az-b.png)

### 8. Private EC2 workload deployment and verification

Launched two Amazon Linux 2023 `t3.micro` instances in separate private subnets with IMDSv2 required. Apache was bootstrapped using instance user data. Verified Session Manager access, Apache operation and local application HTTP responses on both servers.

- [EC2 application instance 1](screenshots/33-private-ec2-instance-1.png)
- [EC2 application instance 2](screenshots/34-private-ec2-instance-2.png)
- [SSM and systemd service validation](screenshots/35-session-manager-apache-service-test.png)
- [Instance 2 HTTP response](screenshots/36-ec2-2-local-http-test.png)
- [Instance 1 SSM and HTTP response](screenshots/37-ec2-1-session-manager-http-test.png)

### 9. Private RDS deployment and database verification

Provisioned RDS PostgreSQL (`db.t3.micro`) in VPC B with public accessibility disabled and credentials managed in Secrets Manager. Installed the PostgreSQL client, downloaded the RDS trust bundle, created `healthcaredb`, and validated a SQL query from both instances over the peered network using TLS 1.3 with `sslmode=verify-full`. Multi-AZ and encryption at rest were verified in the console.

- [RDS provisioning](screenshots/38-rds-provisioning.png)
- [PostgreSQL client installation](screenshots/39-postgresql-client-installation.png)
- [CA certificate download](screenshots/40-rds-ca-certificate-download.png)
- [Database creation and TLS connection](screenshots/41-database-creation-and-tls.png)
- [Successful SQL query and connection verification](screenshots/42-database-query-and-tls-verification.png)
- [Private RDS connectivity settings](screenshots/43-rds-private-connectivity-settings.png)
- [Second EC2 database TLS validation](screenshots/44-ec2-2-database-tls-validation.png)
- [Multi-AZ and storage encryption](screenshots/47-rds-multi-az-encryption-verification.png)

### 10. Application target group

Registered both Apache instances in `wp-app-tg` on HTTP port 80. Configured health checks on `/` expecting HTTP 200.

- [Target group configuration review](screenshots/45-target-group-review.png)
- [Registered targets before ALB association](screenshots/46-target-group-registered.png)

### 11. S3 access and route validation

Uploaded a synthetic healthcare report to Amazon S3 and configured bucket-specific read permissions through the EC2 IAM role. Successfully listed and downloaded the report from both application instances using the AWS CLI.
To validate private S3 connectivity, I temporarily removed the NAT default route from one application subnet. S3 access remained functional while external HTTPS connectivity failed, confirming that S3 traffic was routed through the Gateway VPC Endpoint independently of the NAT Gateway in the tested subnet.

- [Sample object uploaded](screenshots/48-s3-bucket-object-upload.png)
- [Custom inline S3 read policy](screenshots/49-s3-read-policy-attached.png)
- [EC2-1 S3 read](screenshots/50-ec2-1-s3-read-validation.png)
- [EC2-2 S3 read](screenshots/51-ec2-2-s3-read-validation.png)
- [S3 access without NAT default route](screenshots/52-s3-private-connectivity-without-nat.png)

### 12. HTTPS entry point and DNS

Issued a DNS-validated ACM certificate in London, configured the internet-facing ALB with HTTPS 443 and the existing target group, and created a Route 53 A alias for the project subdomain. Browser responses showed both backends serving the demonstration.

- [Registered domain](screenshots/53-domain-registration.png)
- [Issued ACM certificate](screenshots/54-acm-certificate-issued.png)
- [HTTPS listener security policy](screenshots/55-alb-listener-certificate-policy.png)
- [Active load balancer](screenshots/56-https-alb-active.png)
- [Route 53 alias](screenshots/57-route53-alias-record.png)
- [HTTPS response from one backend](screenshots/58-https-response-ec2-1.png)
- [HTTPS response from other backend](screenshots/59-https-response-ec2-2.png)

### 13. Controlled application failure and recovery

Stopped Apache on EC2-1. The target group detected the unhealthy backend and browser refreshes continued to receive responses from EC2-2 only. Restarted Apache manually and confirmed both targets became healthy again.

- [One unhealthy target](screenshots/60-target-unhealthy-failure-test.png)
- [Service stop and restart](screenshots/61-apache-stop-and-start.png)
- [Both targets healthy after recovery](screenshots/62-targets-healthy-recovery.png)
- [Apache recovery evidence](screenshots/63-apache-recovery-evidence.png)

