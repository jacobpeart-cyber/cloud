# Getting Started: Cloud Infrastructure Project Setup Guide

## Phase 1: Foundation Setup (Week 1)

### Step 1: AWS Account Setup ✅

#### 1.1 Create AWS Account
- Go to [aws.amazon.com](https://aws.amazon.com)
- Click "Create an AWS Account"
- Use a dedicated email for this project (e.g., yourname.aws@gmail.com)
- **Important**: Enable MFA immediately after account creation

#### 1.2 Set Billing Alerts (CRITICAL - Do this first!)
```
AWS Console → Billing → Budgets
- Create budget: $10/month
- Set alerts at 50%, 80%, 100%
- Email notifications to your address
```

#### 1.3 Create IAM User for Daily Use
```bash
# Never use root account for daily operations
AWS Console → IAM → Users → Add User
- Username: your-name-admin
- Access type: Both programmatic and console
- Attach policy: AdministratorAccess (for learning only)
- Download credentials CSV (store securely!)
```

### Step 2: Local Development Environment 🖥️

#### 2.1 Install Required Tools

**For Mac:**
```bash
# Install Homebrew first if not installed
/bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"

# Install AWS CLI
brew install awscli

# Install Terraform
brew tap hashicorp/tap
brew install hashicorp/tap/terraform

# Install Git
brew install git

# Install VS Code
brew install --cask visual-studio-code
```

**For Windows:**
```powershell
# Install Chocolatey first
Set-ExecutionPolicy Bypass -Scope Process -Force
[System.Net.ServicePointManager]::SecurityProtocol = [System.Net.ServicePointManager]::SecurityProtocol -bor 3072
iex ((New-Object System.Net.WebClient).DownloadString('https://community.chocolatey.org/install.ps1'))

# Install tools
choco install awscli terraform git vscode -y
```

**For Linux (Ubuntu/Debian):**
```bash
# Update package manager
sudo apt-get update

# Install AWS CLI
curl "https://awscli.amazonaws.com/awscli-exe-linux-x86_64.zip" -o "awscliv2.zip"
unzip awscliv2.zip
sudo ./aws/install

# Install Terraform
wget -O- https://apt.releases.hashicorp.com/gpg | gpg --dearmor | sudo tee /usr/share/keyrings/hashicorp-archive-keyring.gpg
echo "deb [signed-by=/usr/share/keyrings/hashicorp-archive-keyring.gpg] https://apt.releases.hashicorp.com $(lsb_release -cs) main" | sudo tee /etc/apt/sources.list.d/hashicorp.list
sudo apt update && sudo apt install terraform

# Install Git and VS Code
sudo apt install git
sudo snap install code --classic
```

#### 2.2 Configure AWS CLI
```bash
aws configure
# Enter your IAM user credentials:
# AWS Access Key ID: [from CSV]
# AWS Secret Access Key: [from CSV]
# Default region: us-east-1
# Default output format: json

# Verify connection
aws sts get-caller-identity
```

### Step 3: Clone and Configure Project 📁

#### 3.1 Clone This Repository
```bash
# Clone the repository
git clone <repository-url>
cd cloud

# Verify structure
ls -la
```

#### 3.2 Configure Your Environment
```bash
# Navigate to dev environment
cd terraform/environments/dev

# Copy example variables
cp terraform.tfvars.example terraform.tfvars

# Edit with your details
# Update owner_email and any other settings
nano terraform.tfvars  # or use your preferred editor
```

### Step 4: Deploy Your First Infrastructure - VPC 🌐

#### 4.1 Initialize Terraform
```bash
cd terraform/environments/dev

# Initialize Terraform
terraform init

# This will:
# - Download AWS provider plugins
# - Initialize modules
# - Prepare backend
```

#### 4.2 Review the Plan
```bash
# Preview what will be created
terraform plan

# You should see:
# - 1 VPC
# - 1 Internet Gateway
# - 2 Public Subnets
# - 2 Private Subnets
# - 2 Database Subnets
# - 1 Management Subnet
# - 1 NAT Gateway
# - Route tables and associations
# - Subnet groups (RDS, ElastiCache)
```

#### 4.3 Deploy the VPC
```bash
# Apply the configuration
terraform apply

# Review the plan again
# Type 'yes' when prompted
# Wait 5-10 minutes for resources to be created
```

#### 4.4 View Outputs
```bash
# View all outputs
terraform output

# View specific output
terraform output vpc_id
terraform output public_subnet_ids
```

### Step 5: Verify in AWS Console 🔍

1. Log into AWS Console
2. Navigate to VPC service
3. You should see:
   - **VPC**: cloud-portfolio-dev-vpc (10.1.0.0/16)
   - **Internet Gateway**: Attached to VPC
   - **Subnets**: 7 total (2 public, 2 private, 2 database, 1 management)
   - **NAT Gateway**: 1 in public subnet
   - **Route Tables**: 3 (1 public, 2 private)

### Step 6: Understand What You Built 📚

#### Network Architecture Created

```
VPC: 10.1.0.0/16 (cloud-portfolio-dev-vpc)
│
├── Public Subnets (Internet-facing)
│   ├── 10.1.1.0/24 (us-east-1a) → Internet Gateway
│   └── 10.1.2.0/24 (us-east-1b) → Internet Gateway
│
├── Private Subnets (Application Layer)
│   ├── 10.1.10.0/24 (us-east-1a) → NAT Gateway
│   └── 10.1.11.0/24 (us-east-1b) → NAT Gateway
│
├── Database Subnets (Data Layer)
│   ├── 10.1.20.0/24 (us-east-1a) → NAT Gateway
│   └── 10.1.21.0/24 (us-east-1b) → NAT Gateway
│
└── Management Subnet
    └── 10.1.30.0/24 (us-east-1a) → NAT Gateway
```

#### Key Concepts

- **VPC (Virtual Private Cloud)**: Isolated network in AWS
- **CIDR Block**: IP address range (10.1.0.0/16 = 65,536 IPs)
- **Subnets**: Subdivisions of VPC across availability zones
- **Internet Gateway**: Allows public subnets to access internet
- **NAT Gateway**: Allows private subnets outbound internet access
- **Route Tables**: Define how traffic flows between subnets

### Step 7: Current Costs 💰

**Monthly Cost Breakdown:**
- VPC, Subnets, Route Tables: **FREE**
- Internet Gateway: **FREE**
- NAT Gateway: **~$32/month** ($0.045/hour)
- Data Transfer: **~$10/month** (varies by usage)
- **Total: ~$42/month**

**Cost Optimization:**
When not using the infrastructure, destroy it:
```bash
terraform destroy
```

### Step 8: Push Your Changes (Optional) 🐙

If you made custom changes to documentation:

```bash
# Add your changes
git add .

# Commit
git commit -m "docs: Add personal notes to getting started guide"

# Push (if you have a fork)
git push origin main
```

## 🎯 Checkpoint: What You've Accomplished

✅ AWS account with proper security setup
✅ Local development environment configured
✅ Infrastructure deployed with Terraform
✅ Understanding of VPC architecture
✅ First cloud infrastructure running in AWS!

## 🚦 Next Steps (Week 2-3)

### 1. Security Groups Module

Create security groups for different tiers:
- Load Balancer Security Group (port 80, 443)
- Application Security Group (port 8080 from ALB)
- Database Security Group (port 3306 from App)
- Management Security Group (SSH/RDP access)

### 2. EC2 Instances

Deploy your first compute resources:
- Launch template with Amazon Linux 2
- Auto Scaling Group (min: 2, max: 4)
- Application Load Balancer
- Health checks

### 3. Monitoring

Set up basic monitoring:
- CloudWatch dashboards
- Billing alarms
- VPC Flow Logs (optional)

## 💡 Pro Tips for Beginners

### 1. Always Use Free Tier
- t2.micro/t3.micro instances (750 hours/month free)
- 30GB EBS storage free
- 1GB data transfer free
- Free tier lasts 12 months

### 2. Cost Management
- **Stop NAT Gateway when not using** (biggest cost)
- Set up billing alerts immediately
- Use AWS Cost Explorer weekly
- Tag all resources for cost tracking

### 3. Security First
- Never commit credentials to Git
- Use .gitignore (already configured)
- Enable MFA on AWS account
- Rotate access keys regularly
- Use IAM roles instead of access keys when possible

### 4. Learning Resources
- **AWS Free Tier**: https://aws.amazon.com/free/
- **Terraform Docs**: https://registry.terraform.io/providers/hashicorp/aws/latest/docs
- **AWS Well-Architected**: https://aws.amazon.com/architecture/well-architected/
- **VPC Guide**: https://docs.aws.amazon.com/vpc/

## 🆘 Common Issues & Solutions

### Issue: "UnauthorizedOperation" error
```bash
# Solution: Check IAM permissions
aws iam get-user
aws iam list-attached-user-policies --user-name YOUR-USERNAME
```

### Issue: "InvalidSubnet.Conflict"
```bash
# Solution: CIDR conflict with existing VPC
# Check existing VPCs
aws ec2 describe-vpcs

# Use different CIDR in terraform.tfvars
vpc_cidr = "10.2.0.0/16"  # or another range
```

### Issue: Terraform state locked
```bash
# Solution: Force unlock (use carefully!)
terraform force-unlock LOCK_ID
```

### Issue: NAT Gateway costs too high
```bash
# Solution: Temporarily destroy NAT Gateway
terraform destroy -target=module.vpc.aws_nat_gateway.main[0]
terraform destroy -target=module.vpc.aws_eip.nat[0]

# Recreate when needed
terraform apply
```

### Issue: Can't destroy VPC - dependency errors
```bash
# Solution: Destroy in stages
terraform destroy -target=module.vpc.aws_nat_gateway.main
# Wait for NAT Gateway deletion
terraform destroy
```

## 📊 Verify Your Deployment

Run these commands to verify everything is working:

```bash
# Check VPC
aws ec2 describe-vpcs \
  --filters "Name=tag:Project,Values=cloud-portfolio" \
  --query 'Vpcs[0].[VpcId,CidrBlock,State]' \
  --output table

# Check Subnets
aws ec2 describe-subnets \
  --filters "Name=tag:Project,Values=cloud-portfolio" \
  --query 'Subnets[*].[SubnetId,CidrBlock,AvailabilityZone,Tags[?Key==`Name`].Value|[0]]' \
  --output table

# Check NAT Gateways
aws ec2 describe-nat-gateways \
  --filter "Name=tag:Project,Values=cloud-portfolio" \
  --query 'NatGateways[*].[NatGatewayId,State,SubnetId,NatGatewayAddresses[0].PublicIp]' \
  --output table

# Check Route Tables
aws ec2 describe-route-tables \
  --filters "Name=tag:Project,Values=cloud-portfolio" \
  --query 'RouteTables[*].[RouteTableId,Tags[?Key==`Name`].Value|[0],Associations[0].SubnetId]' \
  --output table
```

## 🎓 Understanding the Code

### Terraform Modules

This project uses modular Terraform code:

```
terraform/
├── modules/          # Reusable components
│   └── vpc/         # VPC module
└── environments/    # Environment-specific configs
    └── dev/         # Development environment
```

**Benefits:**
- **Reusability**: Same VPC module for dev, staging, prod
- **Consistency**: Same architecture across environments
- **Maintainability**: Update module once, affects all environments

### Infrastructure as Code Benefits

1. **Version Control**: Track changes over time
2. **Reproducibility**: Deploy identical infrastructure anywhere
3. **Documentation**: Code IS documentation
4. **Automation**: No manual clicking in console
5. **Testing**: Validate before deployment

## Ready for Week 2? 🎯

Before proceeding, ensure:
- [x] VPC deployed successfully
- [x] All resources visible in AWS Console
- [x] Terraform outputs display correctly
- [x] AWS costs < $50/month
- [x] You understand the VPC architecture

**Next Module**: Security Groups and NACLs

---

**Questions?** Open an issue or check the [main README](../README.md) for more information.
