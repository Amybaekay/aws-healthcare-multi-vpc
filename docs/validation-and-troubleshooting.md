# Validation and troubleshooting

The following results were observed in the demonstration. 

| Test | Result | Evidence |
|---|---|---|
| Private administration | Session Manager reached both private instances | [EC2-1](../screenshots/37-ec2-1-session-manager-http-test.png), [EC2-2](../screenshots/36-ec2-2-local-http-test.png) |
| Database query and authenticated TLS | Both EC2 clients connected to healthcaredb | [EC2-1](../screenshots/42-database-query-and-tls-verification.png), [EC2-2](../screenshots/44-ec2-2-database-tls-validation.png) |
| Database redundancy and at-rest encryption | Multi-AZ Yes; encryption Enabled | [Configuration](../screenshots/47-rds-multi-az-encryption-verification.png) |
| S3 read | Both instances listed and downloaded the synthetic report | [EC2-1](../screenshots/50-ec2-1-s3-read-validation.png), [EC2-2](../screenshots/51-ec2-2-s3-read-validation.png) |
| S3 routing without NAT | S3 listing succeeded; external HTTPS timed out after approximately 5 seconds | [Endpoint test](../screenshots/52-s3-private-connectivity-without-nat.png) |
| HTTPS and DNS | Browser received the demonstration from both backends | [Response 1](../screenshots/58-https-response-ec2-1.png), [Response 2](../screenshots/59-https-response-ec2-2.png) |
| Application failure detection | One target unhealthy, other healthy; website still responded on refresh | [Unhealthy](../screenshots/60-target-unhealthy-failure-test.png) |
| Application reintegration | Two healthy targets after Apache restart | [Recovered](../screenshots/62-targets-healthy-recovery.png) |

## Controlled failure test

On EC2-1, Apache was stopped using `sudo systemctl stop httpd`. The status command reported inactive. The ALB probed the root URL and the configured unhealthy threshold was two consecutive failures. The unhealthy target screenshot at 19:28:49 showed EC2-2 healthy and EC2-1 unhealthy. The operator reported that browser requests were served by EC2-2 during the test. At 19:29:53 Apache was manually restarted with `sudo systemctl start httpd`. The target group subsequently reported two healthy targets (19:34:26 screenshot). The configured healthy threshold was five consecutive successes. See the [terminal record](../screenshots/61-apache-stop-and-start.png).



## Troubleshooting record

| Symptom | Diagnosis / resolution |
|---|---|
| Apache/Nginx port conflict | Reviewed service state and listening sockets; retained Apache and disabled Nginx. |
| Permission denied when stopping service | Used authorized sudo and checked service state. |
| CA download permission denied | Downloaded using sudo; a writable home directory is preferable. |
| FATAL database does not exist | Server reached successfully; connected to postgres and created healthcaredb. |
| `\l` reports missing `d.daticulocale` | `psql` 15.20 client versus server 18.3 catalog mismatch. Standard SQL worked; align client major version in future. |

