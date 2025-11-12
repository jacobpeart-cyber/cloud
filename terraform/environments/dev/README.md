# Development Environment

This directory contains Terraform configuration for the **development** environment of the cloud infrastructure project.

## Overview

The development environment is optimized for:
- **Cost efficiency**: Single NAT Gateway, smaller instance types
- **Rapid iteration**: Quick deployment and testing
- **Learning**: Safe environment to experiment and learn

### Architecture

- **VPC CIDR**: 10.1.0.0/16
- **Availability Zones**: 2 (us-east-1a, us-east-1b)
- **Subnets**: Public, Private, Database, Management
- **NAT Gateway**: Single (shared across AZs for cost savings)

## Prerequisites

1. **AWS Account** with appropriate permissions
2. **AWS CLI** configured with credentials
3. **Terraform** >= 1.0 installed
4. **Git** for version control

## Quick Start

### 1. Configure Variables

Copy the example variables file and update with your values:

```bash
cp terraform.tfvars.example terraform.tfvars
```

Edit `terraform.tfvars` and update:
```hcl
owner_email = "your-actual-email@example.com"
```

### 2. Initialize Terraform

```bash
terraform init
```

This will:
- Download required provider plugins (AWS)
- Initialize the backend (local by default)
- Prepare modules for use

### 3. Review the Plan

```bash
terraform plan
```

Review the output to see what resources will be created:
- VPC with DNS support enabled
- Internet Gateway
- Public Subnets (2)
- Private Subnets (2)
- Database Subnets (2)
- Management Subnet (1)
- NAT Gateway (1)
- Route Tables
- Subnet Groups (RDS, ElastiCache)

### 4. Apply the Configuration

```bash
terraform apply
```

Type `yes` when prompted. Deployment takes approximately **5-10 minutes**.

### 5. Verify Deployment

```bash
# View outputs
terraform output

# Check VPC in AWS
aws ec2 describe-vpcs --filters "Name=tag:Project,Values=cloud-portfolio"

# Check subnets
aws ec2 describe-subnets --filters "Name=tag:Project,Values=cloud-portfolio"
```

## What Gets Created

### Network Resources

| Resource | Quantity | Purpose |
|----------|----------|---------|
| VPC | 1 | Network isolation |
| Internet Gateway | 1 | Public internet access |
| NAT Gateway | 1 | Private subnet internet access |
| Public Subnets | 2 | Load balancers, bastion |
| Private Subnets | 2 | Application servers |
| Database Subnets | 2 | RDS, ElastiCache |
| Management Subnet | 1 | Monitoring, VPN |
| Route Tables | 3 | Traffic routing |
| Elastic IPs | 1 | NAT Gateway |

### Supporting Resources

- RDS Subnet Group
- ElastiCache Subnet Group
- VPC Flow Logs (optional)
- CloudWatch Log Group (if Flow Logs enabled)
- IAM Role for Flow Logs (if enabled)

## Cost Breakdown

### Monthly Costs (Development)

| Resource | Cost/Month | Notes |
|----------|------------|-------|
| VPC, Subnets, IGW | $0 | Free |
| NAT Gateway | ~$32 | $0.045/hour |
| Data Transfer (NAT) | ~$10 | Varies by usage |
| VPC Flow Logs | ~$5 | If enabled, varies by traffic |
| **Total** | **~$47** | Estimated |

### Cost Optimization Tips

1. **Stop the NAT Gateway when not needed**:
   ```bash
   # Destroy NAT Gateway only
   terraform destroy -target=module.vpc.aws_nat_gateway.main

   # Recreate when needed
   terraform apply
   ```

2. **Use `single_nat_gateway = true`** (already configured)
   - Saves ~$64/month vs multi-AZ NAT Gateways

3. **Disable Flow Logs in dev** (already configured)
   - Saves ~$5-20/month depending on traffic

4. **Clean up when done**:
   ```bash
   terraform destroy
   ```

## Outputs

After deployment, you'll see these outputs:

```hcl
vpc_id                      = "vpc-xxxxx"
vpc_cidr                    = "10.1.0.0/16"
public_subnet_ids           = ["subnet-xxxxx", "subnet-yyyyy"]
private_subnet_ids          = ["subnet-xxxxx", "subnet-yyyyy"]
database_subnet_ids         = ["subnet-xxxxx", "subnet-yyyyy"]
nat_gateway_public_ips      = ["x.x.x.x"]
db_subnet_group_name        = "cloud-portfolio-dev-db-subnet-group"
elasticache_subnet_group_name = "cloud-portfolio-dev-cache-subnet-group"
```

Use these outputs as inputs for other Terraform configurations or modules.

## Next Steps

Once the VPC is deployed, you can add:

1. **Security Groups** (Week 3-4)
   - ALB Security Group
   - Application Security Group
   - Database Security Group
   - Management Security Group

2. **Compute Resources** (Week 5-6)
   - EC2 Launch Templates
   - Auto Scaling Groups
   - Application Load Balancer

3. **Database Layer** (Week 7-8)
   - RDS MySQL Multi-AZ
   - ElastiCache Redis Cluster

4. **Monitoring** (Week 11-12)
   - CloudWatch Dashboards
   - CloudWatch Alarms
   - SNS Topics for notifications

## Troubleshooting

### Error: "UnauthorizedOperation"

**Solution**: Check IAM permissions
```bash
aws iam get-user
aws sts get-caller-identity
```

### Error: "InvalidSubnet.Conflict"

**Solution**: CIDR block conflict
- Check existing VPCs: `aws ec2 describe-vpcs`
- Use a different CIDR range in `terraform.tfvars`

### Error: "LimitExceeded: VPC"

**Solution**: AWS account limit reached
- Default limit: 5 VPCs per region
- Delete unused VPCs or request limit increase

### NAT Gateway Creation Timeout

**Solution**:
- Wait a few minutes and retry
- Check AWS Service Health Dashboard
- Try a different availability zone

## Cleanup

To destroy all resources:

```bash
# Review what will be destroyed
terraform plan -destroy

# Destroy all resources
terraform destroy
```

**IMPORTANT**: This will delete all resources created by this configuration. Type `yes` to confirm.

## State Management

### Local State (Default)

State file is stored locally in `terraform.tfstate`.

**Warnings**:
- Never commit state files to Git
- State contains sensitive information
- State is not shared with team members

### Remote State (Recommended for Teams)

Uncomment the backend configuration in `main.tf`:

```hcl
backend "s3" {
  bucket         = "your-terraform-state-bucket"
  key            = "dev/terraform.tfstate"
  region         = "us-east-1"
  encrypt        = true
  dynamodb_table = "terraform-state-lock"
}
```

Then run:
```bash
terraform init -migrate-state
```

## Security Best Practices

- ✅ Never commit `terraform.tfvars` to Git
- ✅ Use IAM roles instead of access keys when possible
- ✅ Enable VPC Flow Logs for production environments
- ✅ Rotate AWS access keys regularly
- ✅ Use least privilege IAM policies
- ✅ Enable MFA on AWS account

## Support

For issues or questions:
1. Check the [main README](../../../README.md)
2. Review [Getting Started Guide](../../../documentation/getting-started.md)
3. Open an issue on GitHub
