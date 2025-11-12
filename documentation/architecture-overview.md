# Cloud Network Infrastructure Architecture
## E-Commerce Platform on AWS - Detailed Architecture Documentation

## Table of Contents
1. [Executive Summary](#executive-summary)
2. [Network Foundation](#network-foundation)
3. [Security Architecture](#security-architecture)
4. [High Availability & Scaling](#high-availability--scaling)
5. [Connectivity Solutions](#connectivity-solutions)
6. [Content Delivery](#content-delivery)
7. [Monitoring & Operations](#monitoring--operations)
8. [Disaster Recovery](#disaster-recovery)
9. [Compliance & Governance](#compliance--governance)

---

## Executive Summary

This architecture implements a highly available, scalable, and secure e-commerce platform infrastructure on AWS, designed to support 1M+ daily users with 99.99% uptime.

### Key Metrics
- **Availability**: 99.99% uptime SLA
- **Performance**: <200ms latency (p95)
- **Capacity**: 10,000 requests/second
- **Recovery**: RPO 1 hour, RTO 4 hours
- **Error Rate**: <0.1%

### Design Principles
- **High Availability**: Multi-AZ deployment across all tiers
- **Security**: Zero-trust model with defense in depth
- **Scalability**: Horizontal scaling with auto-scaling groups
- **Cost Optimization**: Right-sized resources with Reserved Instances
- **Automation**: Infrastructure as Code with Terraform

---

## Network Foundation

### Multi-Region Architecture

**Primary Region**: `us-east-1` (N. Virginia)
- Production workloads
- Primary database
- Active-active application tier

**DR Region**: `us-west-2` (Oregon)
- Pilot light configuration
- Cross-region database replication
- Warm standby for critical services

### VPC Architecture

#### Production VPC (10.0.0.0/16)
```
VPC: 10.0.0.0/16 (65,536 IPs)
│
├── Public Subnets (Load Balancer Tier)
│   ├── 10.0.1.0/24 (us-east-1a) - ALB Primary
│   ├── 10.0.2.0/24 (us-east-1b) - ALB Secondary
│   └── 10.0.3.0/24 (us-east-1c) - NAT Gateways
│
├── Private Subnets (Application Tier)
│   ├── 10.0.10.0/24 (us-east-1a) - Web Servers
│   ├── 10.0.11.0/24 (us-east-1b) - Web Servers
│   └── 10.0.12.0/24 (us-east-1c) - Web Servers
│
├── Database Subnets (Data Tier)
│   ├── 10.0.20.0/24 (us-east-1a) - RDS Primary
│   ├── 10.0.21.0/24 (us-east-1b) - RDS Standby
│   └── 10.0.22.0/24 (us-east-1c) - Read Replicas
│
└── Management Subnets
    ├── 10.0.30.0/24 (us-east-1a) - Bastion, VPN
    └── 10.0.31.0/24 (us-east-1b) - Monitoring Tools
```

#### Development VPC (10.1.0.0/16)
- Cost-optimized configuration
- Single NAT Gateway
- 2 AZs for basic redundancy
- Smaller subnets (/24)

#### Staging VPC (10.2.0.0/16)
- Production-like configuration
- Minimal cost while testing production changes
- 2-3 AZs depending on test requirements

### Subnet Design Principles

**Public Subnets**
- Internet-facing resources only
- Application Load Balancers
- NAT Gateways
- Bastion hosts (if required)

**Private Subnets**
- Application servers
- No direct internet access
- Outbound traffic via NAT Gateway
- Primary compute tier

**Database Subnets**
- Isolated data tier
- No internet access
- Communication via private IPs only
- Multi-AZ for high availability

**Management Subnets**
- Operational tools
- VPN endpoints
- Monitoring and logging infrastructure
- Jump boxes for secure access

### Traffic Flow

#### Inbound (User → Application)
```
Internet
  ↓
Route 53 (DNS)
  ↓
CloudFront (CDN)
  ↓
WAF (Security Filtering)
  ↓
Application Load Balancer (Public Subnet)
  ↓
EC2 Auto Scaling Group (Private Subnet)
  ↓
RDS Database (Database Subnet)
```

#### Outbound (Application → Internet)
```
EC2 Instance (Private Subnet)
  ↓
Route Table → NAT Gateway (Public Subnet)
  ↓
Internet Gateway
  ↓
Internet
```

---

## Security Architecture

### Defense in Depth Model

```
Layer 1: Edge Security
├── AWS Shield (DDoS Protection)
├── CloudFront (CDN + Edge Security)
└── WAF (Web Application Firewall)

Layer 2: Network Security
├── Security Groups (Stateful Firewall)
├── Network ACLs (Stateless Firewall)
└── VPC Flow Logs (Traffic Monitoring)

Layer 3: Application Security
├── IAM Roles (Access Control)
├── Encryption in Transit (TLS/SSL)
└── Application-level Authentication

Layer 4: Data Security
├── Encryption at Rest (KMS)
├── Database Encryption (RDS)
└── S3 Bucket Encryption
```

### Security Groups

#### ALB Security Group
```hcl
Inbound Rules:
  - Port 443 (HTTPS) from 0.0.0.0/0
  - Port 80 (HTTP) from 0.0.0.0/0 (redirect to 443)

Outbound Rules:
  - Port 8080 to Application Security Group
```

#### Application Security Group
```hcl
Inbound Rules:
  - Port 8080 from ALB Security Group
  - Port 22 from Management Security Group (SSH)

Outbound Rules:
  - Port 3306 to Database Security Group
  - Port 443 to 0.0.0.0/0 (HTTPS for external APIs)
  - Port 6379 to ElastiCache Security Group
```

#### Database Security Group
```hcl
Inbound Rules:
  - Port 3306 from Application Security Group

Outbound Rules:
  - None (database doesn't initiate connections)
```

#### Management Security Group
```hcl
Inbound Rules:
  - Port 22 from Corporate IP ranges (SSH)
  - Port 443 from Corporate IP ranges (HTTPS)

Outbound Rules:
  - Port 22 to Application Security Group
  - Port 443 to 0.0.0.0/0
```

### Network ACLs

**Public Subnet NACL**
```
Inbound:
  100: Allow HTTP (80) from 0.0.0.0/0
  110: Allow HTTPS (443) from 0.0.0.0/0
  120: Allow Ephemeral ports (1024-65535) from 0.0.0.0/0
  *: Deny all

Outbound:
  100: Allow HTTP (80) to 0.0.0.0/0
  110: Allow HTTPS (443) to 0.0.0.0/0
  120: Allow Ephemeral ports (1024-65535) to 0.0.0.0/0
  *: Deny all
```

### WAF Configuration

**Rule Groups**:
1. **SQL Injection Protection**
   - Pattern matching for SQL keywords
   - Query string inspection
   - POST body inspection

2. **XSS Protection**
   - Script tag detection
   - JavaScript event handler detection
   - Base64 encoded payload detection

3. **Rate Limiting**
   - 2,000 requests per 5 minutes per IP
   - Automatic blocking for 1 hour
   - CloudWatch alerts on threshold breach

4. **Geo-Blocking**
   - Allow: US, CA, UK, EU countries
   - Block: High-risk countries
   - Exception list for business partners

### Encryption Strategy

**In Transit**:
- TLS 1.2+ for all HTTPS traffic
- ACM-managed certificates
- Perfect Forward Secrecy enabled

**At Rest**:
- EBS volumes encrypted with KMS
- RDS encryption enabled
- S3 buckets with default encryption
- ElastiCache encryption enabled

---

## High Availability & Scaling

### Application Load Balancer

**Configuration**:
```hcl
Type: Application Load Balancer
Scheme: Internet-facing
IP Address Type: IPv4
Availability Zones: 3 (us-east-1a, 1b, 1c)
Cross-Zone Load Balancing: Enabled
```

**Health Checks**:
```hcl
Protocol: HTTP
Path: /health
Port: 8080
Healthy Threshold: 2
Unhealthy Threshold: 3
Timeout: 5 seconds
Interval: 30 seconds
Success Codes: 200
```

**SSL/TLS**:
- ACM certificate for *.yourdomain.com
- Security Policy: ELBSecurityPolicy-TLS-1-2-2017-01
- HTTP to HTTPS redirect

### Auto Scaling Groups

**Configuration**:
```hcl
Launch Template: app-server-v1
Min Size: 2
Desired Capacity: 4
Max Size: 10
Health Check Type: ELB
Health Check Grace Period: 300 seconds
```

**Scaling Policies**:

1. **Target Tracking - CPU**
   - Metric: Average CPU Utilization
   - Target: 70%
   - Warm-up: 300 seconds

2. **Step Scaling - Requests**
   - Metric: RequestCountPerTarget
   - Thresholds:
     - Add 2 instances if >10,000 requests/minute
     - Add 4 instances if >20,000 requests/minute
     - Remove 1 instance if <2,000 requests/minute

3. **Scheduled Scaling**
   - Weekday peak hours (9 AM - 6 PM EST): Min 4, Desired 6
   - Weekend: Min 2, Desired 3
   - Night hours: Min 2, Desired 2

**Warm Pool**:
- Pool Size: 2 instances
- State: Stopped
- Reduces scale-out time by 90%

### Database High Availability

**RDS Multi-AZ**:
```hcl
Engine: MySQL 8.0
Instance Class: db.r6g.2xlarge (production)
Storage: 500GB GP3 (16,000 IOPS)
Multi-AZ: Enabled
Backup Window: 03:00-04:00 UTC
Maintenance Window: Sun 04:00-05:00 UTC
Backup Retention: 7 days
```

**Read Replicas**:
- 3 read replicas across different AZs
- Asynchronous replication
- Read-only endpoints for reporting
- Automatic promotion on primary failure

**Aurora Alternative** (Future Migration):
```hcl
Engine: Amazon Aurora MySQL
Instances: 1 writer + 2 readers
Storage: Auto-scaling up to 128TB
Endpoints: Cluster (write), Reader (read)
Global Database: Enabled for DR region
```

### ElastiCache Redis

**Cluster Configuration**:
```hcl
Engine: Redis 7.0
Node Type: cache.r6g.large
Shards: 3
Replicas per Shard: 2
Multi-AZ: Enabled
Automatic Failover: Enabled
```

**Use Cases**:
- Session storage
- Database query caching
- Rate limiting counters
- Real-time analytics

---

## Connectivity Solutions

### Internet Connectivity

**Internet Gateway**:
- One per VPC
- Highly available by design
- No bandwidth constraints
- Attached to VPC

**NAT Gateways**:
- Production: 3 (one per AZ) for HA
- Development: 1 (cost optimization)
- 45 Gbps bandwidth
- Managed by AWS (no maintenance)

### Hybrid Connectivity

**AWS Direct Connect (Primary)**:
```hcl
Connection Type: Dedicated
Bandwidth: 10 Gbps
Location: Equinix DC2 (Ashburn, VA)
Virtual Interfaces:
  - Private VIF to Production VPC
  - Private VIF to Management VPC
BGP ASN: 65000 (customer), 7224 (AWS)
```

**Site-to-Site VPN (Backup)**:
```hcl
Type: IPSec VPN
Tunnels: 2 (redundant)
Routing: BGP (dynamic)
Encryption: AES-256
Perfect Forward Secrecy: Enabled
Dead Peer Detection: Enabled
```

### VPC Connectivity

**VPC Peering**:
```
Production VPC ↔ Development VPC
Production VPC ↔ Staging VPC
Production VPC ↔ Management VPC
```

**Transit Gateway** (Scalable Alternative):
```hcl
Attachments:
  - Production VPC
  - Staging VPC
  - Development VPC
  - VPN Connection
  - Direct Connect Gateway
Route Tables: Isolated per environment
```

---

## Content Delivery

### CloudFront Distribution

**Configuration**:
```hcl
Origin:
  - ALB (dynamic content)
  - S3 Bucket (static assets)
Price Class: All Edge Locations
HTTP Version: HTTP/2, HTTP/3
IPv6: Enabled
SSL Certificate: ACM (*.yourdomain.com)
Minimum TLS: 1.2
```

**Caching Behaviors**:
```hcl
Pattern: /static/*
  - TTL: 86400 seconds (24 hours)
  - Forward Query Strings: No
  - Compress Objects: Yes

Pattern: /api/*
  - TTL: 0 (no cache)
  - Forward Headers: Host, Authorization
  - Forward Cookies: All

Pattern: /images/*
  - TTL: 2592000 seconds (30 days)
  - Compress Objects: Yes
  - Origin Access Identity: Enabled
```

### S3 Static Assets

**Configuration**:
```hcl
Bucket: static.yourdomain.com
Versioning: Enabled
Encryption: AES-256 (SSE-S3)
Lifecycle Rules:
  - Transition to IA after 30 days
  - Transition to Glacier after 90 days
  - Delete after 365 days
Origin Access Identity: CloudFront only
Block Public Access: Enabled
```

---

## Monitoring & Operations

### CloudWatch

**Metrics**:
- EC2: CPU, Network, Disk, Memory (CloudWatch Agent)
- ALB: Request Count, Latency, HTTP Errors
- RDS: CPU, Connections, Replication Lag, IOPS
- ElastiCache: CPU, Memory, Evictions, Connections

**Dashboards**:
1. **Application Health**: Request rate, latency, errors
2. **Infrastructure**: CPU, memory, disk across all EC2
3. **Database**: Connections, queries, replication
4. **Cost**: Daily spend by service

**Alarms**:
```hcl
High Priority:
  - ALB 5XX errors > 10/minute
  - RDS CPU > 80% for 5 minutes
  - Auto Scaling at max capacity
  - Database replication lag > 60 seconds

Medium Priority:
  - ALB latency > 500ms (p95)
  - EC2 CPU > 80% for 10 minutes
  - RDS storage < 20%
  - ElastiCache evictions > 100/minute

Low Priority:
  - Unusual traffic patterns
  - Scheduled job failures
  - Certificate expiration (30 days)
```

### VPC Flow Logs

**Configuration**:
```hcl
Traffic Type: ALL (Accept + Reject)
Destination: S3 Bucket
Format: Custom
Fields:
  - srcaddr, dstaddr, srcport, dstport
  - protocol, packets, bytes
  - start, end, action, log-status
Lifecycle: 90 days retention
```

**Analysis**:
- Athena queries for investigation
- Security Hub integration
- Anomaly detection with GuardDuty

### AWS X-Ray

**Instrumentation**:
- Application: Node.js SDK
- Sampling: 10% of requests
- Annotations: User ID, Request ID, Feature Flags

**Use Cases**:
- Identify slow database queries
- Track third-party API latency
- Visualize service dependencies
- Debug errors in production

---

## Disaster Recovery

### Backup Strategy

**RDS Automated Backups**:
- Daily snapshots
- 7-day retention (production)
- Point-in-time recovery
- Cross-region copy to us-west-2

**EBS Snapshots**:
- Every 6 hours via AWS Backup
- 30-day retention
- Lifecycle management
- Cross-region copy

**S3 Cross-Region Replication**:
```hcl
Source: us-east-1
Destination: us-west-2
Replication Time Control: 15 minutes
Delete Marker Replication: Enabled
Encryption: Enabled
```

### DR Implementation

**Pilot Light Strategy**:

**US-West-2 (DR Region)**:
```hcl
Always Running:
  - VPC with minimal subnets
  - RDS read replica (can be promoted)
  - S3 buckets (replicated)
  - Route 53 health checks

On Failover:
  - Promote read replica to primary
  - Launch EC2 from AMIs
  - Activate Auto Scaling Groups
  - Update Route 53 DNS
  - Enable CloudFront failover
```

**RPO/RTO**:
- **RPO (Recovery Point Objective)**: 1 hour
  - Database replication lag < 60 seconds
  - S3 replication < 15 minutes

- **RTO (Recovery Time Objective)**: 4 hours
  - DNS propagation: 60 seconds (low TTL)
  - EC2 launch: 10 minutes
  - Application startup: 15 minutes
  - Testing and verification: 3 hours

### DR Runbook

```bash
# 1. Assess situation
aws rds describe-db-instances --region us-east-1

# 2. Promote DR database
aws rds promote-read-replica \
  --db-instance-identifier dr-database \
  --region us-west-2

# 3. Launch application tier
aws autoscaling update-auto-scaling-group \
  --auto-scaling-group-name app-asg-dr \
  --desired-capacity 4 \
  --region us-west-2

# 4. Update Route 53
aws route53 change-resource-record-sets \
  --hosted-zone-id Z123456 \
  --change-batch file://failover.json

# 5. Verify
curl -I https://www.yourdomain.com
aws cloudwatch get-metric-statistics...
```

---

## Compliance & Governance

### AWS Organizations

**Structure**:
```
Root
├── Production OU
│   └── Production Account (111111111111)
├── Non-Production OU
│   ├── Staging Account (222222222222)
│   └── Development Account (333333333333)
└── Security OU
    └── Security Account (444444444444)
```

**Service Control Policies**:
```json
{
  "Version": "2012-10-17",
  "Statement": [
    {
      "Effect": "Deny",
      "Action": [
        "ec2:RunInstances"
      ],
      "Resource": "*",
      "Condition": {
        "StringNotEquals": {
          "ec2:InstanceType": [
            "t3.micro",
            "t3.small",
            "t3.medium"
          ]
        }
      }
    }
  ]
}
```

### Security Compliance

**AWS Config Rules**:
- encrypted-volumes: All EBS must be encrypted
- rds-encryption-enabled: All RDS must be encrypted
- s3-bucket-public-read-prohibited
- vpc-flow-logs-enabled
- iam-password-policy-check

**AWS Security Hub**:
- CIS AWS Foundations Benchmark
- PCI DSS
- AWS Foundational Security Best Practices

**AWS GuardDuty**:
- Threat detection
- Suspicious API calls
- Compromised instances
- Unusual network traffic

---

## Cost Optimization

### Reserved Instances & Savings Plans

**Compute**:
- 1-year Reserved Instances for baseline capacity
- 3-year for predictable workloads
- Spot Instances for batch jobs

**Database**:
- 1-year RDS Reserved Instances
- Aurora Reserved Instances after migration

### Cost Breakdown (Production - Monthly)

| Service | Cost | Optimization |
|---------|------|--------------|
| EC2 Instances | $2,500 | RIs, Auto Scaling |
| RDS Multi-AZ | $1,200 | RIs, right-sizing |
| NAT Gateways | $800 | VPC Endpoints |
| ALB | $500 | Consolidation |
| Data Transfer | $400 | CloudFront caching |
| ElastiCache | $350 | Reserved nodes |
| S3 Storage | $200 | Lifecycle policies |
| CloudWatch | $150 | Log retention |
| **Total** | **$6,100** | 40% savings |

### Cost Monitoring

**AWS Budgets**:
```hcl
Monthly Budget: $7,000
Alerts:
  - 80% ($5,600): Email to team
  - 90% ($6,300): Email to management
  - 100% ($7,000): Stop non-essential resources
  - 110% ($7,700): Emergency review
```

**Tagging Strategy**:
```hcl
Required Tags:
  - Environment: dev|staging|production
  - Project: cloud-portfolio
  - Owner: email@example.com
  - CostCenter: engineering
  - Terraform: true
```

---

## Future Enhancements

### Phase 2 (Months 4-6)
- [ ] Migrate to Aurora Global Database
- [ ] Implement AWS App Mesh for service mesh
- [ ] Add AWS Secrets Manager
- [ ] Implement blue/green deployments

### Phase 3 (Months 7-9)
- [ ] Containerization with ECS/Fargate
- [ ] CI/CD with AWS CodePipeline
- [ ] Infrastructure testing with Terratest
- [ ] Multi-region active-active

### Phase 4 (Months 10-12)
- [ ] Kubernetes migration (EKS)
- [ ] Machine learning with SageMaker
- [ ] Serverless functions (Lambda)
- [ ] Real-time analytics (Kinesis)

---

**Document Version**: 1.0
**Last Updated**: 2024
**Owner**: Cloud Infrastructure Team
**Review Cycle**: Quarterly
