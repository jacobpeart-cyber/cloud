# VPC Module

This module creates a complete VPC infrastructure with multi-tier subnet architecture following AWS best practices.

## Features

- VPC with customizable CIDR block
- Multi-AZ deployment for high availability
- Four-tier subnet architecture:
  - **Public Subnets**: For load balancers and internet-facing resources
  - **Private Subnets**: For application servers
  - **Database Subnets**: For RDS and ElastiCache
  - **Management Subnets**: For bastion hosts, VPN, monitoring tools
- Internet Gateway for public internet access
- NAT Gateways for private subnet internet access (configurable: single or per-AZ)
- Route tables with appropriate routing rules
- VPC Flow Logs support
- Database and ElastiCache subnet groups

## Usage

```hcl
module "vpc" {
  source = "../../modules/vpc"

  project_name       = "my-project"
  environment        = "production"
  vpc_cidr           = "10.0.0.0/16"
  availability_zones = ["us-east-1a", "us-east-1b", "us-east-1c"]

  public_subnet_cidrs     = ["10.0.1.0/24", "10.0.2.0/24", "10.0.3.0/24"]
  private_subnet_cidrs    = ["10.0.10.0/24", "10.0.11.0/24", "10.0.12.0/24"]
  database_subnet_cidrs   = ["10.0.20.0/24", "10.0.21.0/24", "10.0.22.0/24"]
  management_subnet_cidrs = ["10.0.30.0/24", "10.0.31.0/24"]

  enable_nat_gateway  = true
  single_nat_gateway  = false  # Use one NAT Gateway per AZ for HA
  enable_flow_logs    = true

  tags = {
    Terraform   = "true"
    Environment = "production"
  }
}
```

## Cost Considerations

- **NAT Gateways**: Most expensive component (~$0.045/hour per gateway + data transfer)
  - Single NAT Gateway (dev): ~$32/month + data transfer
  - Multi-AZ NAT Gateways (prod): ~$96/month + data transfer (3 AZs)
- **VPC, Subnets, Route Tables**: Free
- **Internet Gateway**: Free
- **VPC Flow Logs**: CloudWatch Logs storage costs apply

### Cost Optimization

For development environments:
```hcl
enable_nat_gateway = true
single_nat_gateway = true  # Use single NAT Gateway to save costs
```

For production:
```hcl
enable_nat_gateway = true
single_nat_gateway = false  # Multi-AZ for high availability
```

## Inputs

| Name | Description | Type | Default | Required |
|------|-------------|------|---------|----------|
| project_name | Name of the project | string | - | yes |
| environment | Environment name | string | - | yes |
| vpc_cidr | CIDR block for VPC | string | - | yes |
| availability_zones | List of AZs | list(string) | - | yes |
| public_subnet_cidrs | Public subnet CIDRs | list(string) | - | yes |
| private_subnet_cidrs | Private subnet CIDRs | list(string) | - | yes |
| database_subnet_cidrs | Database subnet CIDRs | list(string) | - | yes |
| management_subnet_cidrs | Management subnet CIDRs | list(string) | [] | no |
| enable_nat_gateway | Enable NAT Gateway | bool | true | no |
| single_nat_gateway | Use single NAT Gateway | bool | false | no |
| enable_flow_logs | Enable VPC Flow Logs | bool | false | no |

## Outputs

| Name | Description |
|------|-------------|
| vpc_id | ID of the VPC |
| vpc_cidr | CIDR block of the VPC |
| public_subnet_ids | List of public subnet IDs |
| private_subnet_ids | List of private subnet IDs |
| database_subnet_ids | List of database subnet IDs |
| management_subnet_ids | List of management subnet IDs |
| nat_gateway_ids | List of NAT Gateway IDs |
| db_subnet_group_name | Name of the RDS subnet group |

## Architecture

```
VPC (10.0.0.0/16)
├── Public Subnets (Internet-facing)
│   ├── 10.0.1.0/24 (AZ-1a) - Load Balancers
│   ├── 10.0.2.0/24 (AZ-1b) - Load Balancers
│   └── 10.0.3.0/24 (AZ-1c) - NAT Gateways
│
├── Private Subnets (Application Layer)
│   ├── 10.0.10.0/24 (AZ-1a) - Web Servers
│   ├── 10.0.11.0/24 (AZ-1b) - Web Servers
│   └── 10.0.12.0/24 (AZ-1c) - Web Servers
│
├── Database Subnets (Data Layer)
│   ├── 10.0.20.0/24 (AZ-1a) - Primary RDS
│   ├── 10.0.21.0/24 (AZ-1b) - Standby RDS
│   └── 10.0.22.0/24 (AZ-1c) - Read Replicas
│
└── Management Subnets
    ├── 10.0.30.0/24 (AZ-1a) - Bastion, VPN
    └── 10.0.31.0/24 (AZ-1b) - Monitoring
```

## Security Considerations

- Public subnets have route to Internet Gateway
- Private subnets route through NAT Gateway for outbound traffic
- Database subnets are isolated with no direct internet access
- VPC Flow Logs can be enabled for traffic monitoring
- Network ACLs can be added for additional security layer
