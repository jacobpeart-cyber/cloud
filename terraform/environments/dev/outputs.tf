# Development Environment - Outputs

# VPC Outputs
output "vpc_id" {
  description = "ID of the VPC"
  value       = module.vpc.vpc_id
}

output "vpc_cidr" {
  description = "CIDR block of the VPC"
  value       = module.vpc.vpc_cidr
}

output "vpc_arn" {
  description = "ARN of the VPC"
  value       = module.vpc.vpc_arn
}

# Subnet Outputs
output "public_subnet_ids" {
  description = "List of public subnet IDs"
  value       = module.vpc.public_subnet_ids
}

output "private_subnet_ids" {
  description = "List of private subnet IDs"
  value       = module.vpc.private_subnet_ids
}

output "database_subnet_ids" {
  description = "List of database subnet IDs"
  value       = module.vpc.database_subnet_ids
}

output "management_subnet_ids" {
  description = "List of management subnet IDs"
  value       = module.vpc.management_subnet_ids
}

# NAT Gateway Outputs
output "nat_gateway_ids" {
  description = "List of NAT Gateway IDs"
  value       = module.vpc.nat_gateway_ids
}

output "nat_gateway_public_ips" {
  description = "Public IP addresses of NAT Gateways"
  value       = module.vpc.nat_gateway_public_ips
}

# Subnet Group Outputs
output "db_subnet_group_name" {
  description = "Name of the RDS database subnet group"
  value       = module.vpc.db_subnet_group_name
}

output "elasticache_subnet_group_name" {
  description = "Name of the ElastiCache subnet group"
  value       = module.vpc.elasticache_subnet_group_name
}

# Network Information
output "availability_zones" {
  description = "Availability zones used in this deployment"
  value       = module.vpc.availability_zones
}

# Summary Output
output "network_summary" {
  description = "Summary of network configuration"
  value = {
    vpc_id             = module.vpc.vpc_id
    vpc_cidr           = module.vpc.vpc_cidr
    availability_zones = module.vpc.availability_zones
    public_subnets     = length(module.vpc.public_subnet_ids)
    private_subnets    = length(module.vpc.private_subnet_ids)
    database_subnets   = length(module.vpc.database_subnet_ids)
    nat_gateways       = length(module.vpc.nat_gateway_ids)
  }
}
