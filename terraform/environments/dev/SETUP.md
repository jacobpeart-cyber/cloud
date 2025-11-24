# Development Environment Setup Guide

This guide will help you initialize and deploy the development environment infrastructure using Terraform.

## Prerequisites

Before you begin, ensure you have:

1. **Terraform installed** (version >= 1.0)
   - Download from: https://www.terraform.io/downloads
   - Verify installation: `terraform version`

2. **AWS CLI configured**
   - Install from: https://aws.amazon.com/cli/
   - Configure credentials: `aws configure`
   - Verify: `aws sts get-caller-identity`

3. **AWS Account Access**
   - IAM permissions to create VPCs, subnets, route tables, internet gateways, NAT gateways
   - Recommended: Admin access for initial setup

## Initial Setup

### 1. Create Your Variables File

```powershell
# Navigate to the dev environment directory
cd terraform\environments\dev

# Copy the example file to create your variables file
Copy-Item terraform.tfvars.example terraform.tfvars

# Edit terraform.tfvars and update the owner_email
# The file is already configured with sensible defaults for development
```

**Important:** The `terraform.tfvars` file is gitignored and will never be committed to version control.

### 2. Review Configuration

Review the `terraform.tfvars` file:
- ✅ `owner_email`: Set to your email (jacobspeart@gmail.com)
- ✅ `aws_region`: us-east-1 (or change to your preferred region)
- ✅ `vpc_cidr`: 10.1.0.0/16 (dev environment network)
- ✅ `enable_nat_gateway`: true (allows private subnet internet access)
- ✅ `single_nat_gateway`: true (cost optimization: ~$32/month vs ~$64/month)
- ✅ `enable_flow_logs`: false (can enable for traffic monitoring)

## Deployment Steps

### 1. Initialize Terraform

```powershell
terraform init
```

This command will:
- Download the AWS provider (~5.0)
- Initialize the backend
- Prepare the working directory

**Expected output:** "Terraform has been successfully initialized!"

### 2. Validate Configuration

```powershell
terraform validate
```

This verifies that your configuration is syntactically valid.

**Expected output:** "Success! The configuration is valid."

### 3. Preview Changes (Plan)

```powershell
terraform plan
```

This shows what resources will be created without actually creating them.

**Expected resources to be created:**
- 1 VPC (10.1.0.0/16)
- 2 Public subnets (for load balancers)
- 2 Private subnets (for application servers)
- 2 Database subnets (for RDS, ElastiCache)
- 1 Management subnet (for bastion/monitoring)
- 1 Internet Gateway
- 1 NAT Gateway (in us-east-1a)
- Route tables and associations
- DB and ElastiCache subnet groups
- Security group for VPC endpoints
- VPC Flow Logs resources (if enabled)

**Estimated cost:** ~$32-35/month for the NAT Gateway (other resources are mostly free tier eligible)

### 4. Apply Configuration

```powershell
terraform apply
```

Review the plan one more time, then type `yes` to proceed.

**Deployment time:** Approximately 2-3 minutes

### 5. Verify Deployment

```powershell
# View all created resources
terraform show

# Check specific outputs
terraform output

# Verify in AWS Console or CLI
aws ec2 describe-vpcs --filters "Name=tag:Project,Values=cloud-portfolio" --query 'Vpcs[*].[VpcId,CidrBlock,Tags[?Key==`Name`].Value|[0]]' --output table
```

## What Gets Created

### Network Architecture

```
┌─────────────────────────────────────────────────────────────┐
│ VPC: cloud-portfolio-dev (10.1.0.0/16)                      │
├─────────────────────────────────────────────────────────────┤
│                                                               │
│  ┌──────────────┐  ┌──────────────┐                        │
│  │  us-east-1a  │  │  us-east-1b  │                        │
│  ├──────────────┤  ├──────────────┤                        │
│  │ Public       │  │ Public       │  (Load Balancers)      │
│  │ 10.1.1.0/24  │  │ 10.1.2.0/24  │                        │
│  ├──────────────┤  ├──────────────┤                        │
│  │ Private      │  │ Private      │  (App Servers)         │
│  │ 10.1.10.0/24 │  │ 10.1.11.0/24 │                        │
│  ├──────────────┤  ├──────────────┤                        │
│  │ Database     │  │ Database     │  (RDS, ElastiCache)    │
│  │ 10.1.20.0/24 │  │ 10.1.21.0/24 │                        │
│  └──────────────┘  └──────────────┘                        │
│                                                               │
│  ┌──────────────┐                                           │
│  │ Management   │  (Bastion, Monitoring)                    │
│  │ 10.1.30.0/24 │                                           │
│  └──────────────┘                                           │
│                                                               │
│  Internet Gateway ──> NAT Gateway (us-east-1a)              │
└─────────────────────────────────────────────────────────────┘
```

### Resource Details

1. **VPC**
   - CIDR: 10.1.0.0/16
   - DNS hostnames: Enabled
   - DNS support: Enabled

2. **Subnets** (7 total)
   - Public: Internet-accessible via Internet Gateway
   - Private: Internet access via NAT Gateway
   - Database: Isolated, DB subnet group created
   - Management: For operational tools

3. **Routing**
   - Public route table: Routes to Internet Gateway
   - Private route tables: Routes to NAT Gateway
   - Database route tables: No internet access

4. **NAT Gateway**
   - Single NAT Gateway in us-east-1a (cost optimization)
   - Elastic IP assigned
   - Serves all private subnets

## Cost Breakdown

| Resource | Estimated Monthly Cost | Notes |
|----------|----------------------|-------|
| NAT Gateway | ~$32.40 | $0.045/hour |
| NAT Gateway Data | ~$0.90 | $0.045/GB (assuming 20GB/month) |
| VPC | $0.00 | Free |
| Subnets | $0.00 | Free |
| Internet Gateway | $0.00 | Free |
| Route Tables | $0.00 | Free |
| Elastic IP | $0.00 | Free when attached to NAT Gateway |
| **Total** | **~$33-35/month** | |

### Cost Optimization Tips

- **NAT Gateway:** Required for private subnet internet access (package updates, external APIs)
  - Alternative: Use NAT Instances (~$3-5/month) but less reliable
  - Alternative: No NAT Gateway if no internet access needed from private subnets

- **VPC Flow Logs:** Disabled by default
  - Cost: ~$0.50-2/month for CloudWatch Logs storage
  - Enable only when needed for troubleshooting

## Common Commands

### Check Infrastructure State

```powershell
# Show current state
terraform show

# List all resources
terraform state list

# Show specific resource
terraform state show module.vpc.aws_vpc.main
```

### Update Infrastructure

```powershell
# After making changes to .tf files
terraform plan
terraform apply
```

### Destroy Infrastructure

```powershell
# WARNING: This will delete all resources!
terraform destroy

# To destroy specific resources
terraform destroy -target=module.vpc
```

## Troubleshooting

### Issue: "Error: error creating VPC: VpcLimitExceeded"

**Solution:** AWS accounts have a default limit of 5 VPCs per region. Delete unused VPCs or request a limit increase.

```powershell
# List all VPCs
aws ec2 describe-vpcs --query 'Vpcs[*].[VpcId,CidrBlock,Tags[?Key==`Name`].Value|[0]]' --output table

# Delete unused VPC (be careful!)
aws ec2 delete-vpc --vpc-id vpc-xxxxx
```

### Issue: "Error: UnauthorizedOperation"

**Solution:** Your IAM user/role lacks necessary permissions. Ensure you have:
- ec2:CreateVpc, ec2:CreateSubnet, ec2:CreateInternetGateway
- ec2:CreateNatGateway, ec2:AllocateAddress
- ec2:CreateRouteTable, ec2:CreateRoute

### Issue: Terraform state is locked

**Solution:** If a previous operation was interrupted:

```powershell
# Force unlock (use the lock ID from the error message)
terraform force-unlock <lock-id>
```

## Next Steps

After successful deployment:

1. **Verify connectivity:**
   ```powershell
   # Test VPC endpoints
   aws ec2 describe-vpcs --vpc-ids <your-vpc-id>
   ```

2. **Enable VPC Flow Logs (optional):**
   - Edit `terraform.tfvars`: Set `enable_flow_logs = true`
   - Run `terraform apply`

3. **Add more infrastructure:**
   - EC2 instances
   - RDS databases
   - Load balancers
   - Auto Scaling groups

4. **Configure remote state (recommended for team collaboration):**
   - Uncomment the S3 backend in `main.tf`
   - Create S3 bucket and DynamoDB table for state locking
   - Run `terraform init -migrate-state`

## Security Best Practices

✅ **Implemented:**
- Private subnets for application and database tiers
- Network segmentation with separate subnet layers
- Default tags for resource tracking
- Cost-optimized NAT Gateway configuration

🔒 **Recommended Next Steps:**
1. Enable VPC Flow Logs for production
2. Configure Network ACLs for additional security layer
3. Implement Security Groups for EC2 instances
4. Set up AWS Config for compliance monitoring
5. Enable AWS GuardDuty for threat detection

## Documentation

- [VPC Module Documentation](../../modules/vpc/README.md)
- [AWS VPC Best Practices](https://docs.aws.amazon.com/vpc/latest/userguide/vpc-best-practices.html)
- [Terraform AWS Provider](https://registry.terraform.io/providers/hashicorp/aws/latest/docs)

## Support

For issues or questions:
- Check the main project [README](../../../README.md)
- Review Terraform documentation
- Contact: jacobspeart@gmail.com
