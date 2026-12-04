# Cleanup and cost control

1. Removed only the project Route 53 application alias; preserved the existing registered domain, hosted zone, and unrelated records.

2. Terminated the two lab EC2 instances and verified associated EBS volumes and snapshots against retention requirements.

3. Disabled the RDS deletion protection, the RDS instance and verified deletion finishes.The database entered Deleting and subsequently confirmed completion.

4. Empty the disposable S3 bucket,then removed the bucket. Preserved unrelated buckets and data.

5. Deleted the interface endpoints and S3 gateway endpoint; verified the managed endpoint routes disappear.

6. Removed NAT routes, deleted both NAT gateways, verified deletion and released their allocated Elastic IPs. 

7. Removed peering routes and the peering connection. Removed dependencies on custom SGs; deleted related SGs, DB subnet group, subnets, custom route tables, IGW and both VPCs.

8. Remove the IAM inline policy, role and instance profile. Checked the CloudWatch logs and other retained assets against retention policy.

Inspected the AWS Billing and Cost Management console after usage data had settled; charges incurred during the build appeared. Multi-AZ RDS, provisioned IOPS, NAT gateways, interface endpoints, load balancer and public IPv4 allocations were notable cost drivers. 