###############################################################################
# outputs.tf  –  Root module outputs
###############################################################################

# ── Transit Gateways ──────────────────────────────────────────────────────────
output "east1_tgw_id" {
  description = "us-east-1 Transit Gateway ID."
  value       = module.east1_tgw.tgw_id
}

output "west2_tgw_id" {
  description = "us-west-2 Transit Gateway ID."
  value       = module.west2_tgw.tgw_id
}

output "tgw_peering_attachment_id" {
  description = "Cross-region TGW peering attachment ID."
  value       = module.tgw_peering.peering_attachment_id
}

# ── TGW Route Table IDs ───────────────────────────────────────────────────────
output "east1_tgw_route_tables" {
  description = "us-east-1 TGW route table IDs."
  value = {
    spoke_rt    = module.east1_tgw.spoke_rt_id
    security_rt = module.east1_tgw.security_rt_id
    peering_rt  = module.east1_tgw.peering_rt_id
  }
}

output "west2_tgw_route_tables" {
  description = "us-west-2 TGW route table IDs."
  value = {
    spoke_rt    = module.west2_tgw.spoke_rt_id
    security_rt = module.west2_tgw.security_rt_id
    peering_rt  = module.west2_tgw.peering_rt_id
  }
}

# ── Security VPCs ─────────────────────────────────────────────────────────────
output "east1_security_vpc_id" {
  description = "us-east-1 Security VPC ID."
  value       = module.east1_security_vpc.vpc_id
}

output "west2_security_vpc_id" {
  description = "us-west-2 Security VPC ID."
  value       = module.west2_security_vpc.vpc_id
}

output "east1_palo_alto_mgmt_ips" {
  description = "us-east-1 Palo Alto management interface private IPs."
  value       = module.east1_security_vpc.pa_mgmt_private_ips
}

output "west2_palo_alto_mgmt_ips" {
  description = "us-west-2 Palo Alto management interface private IPs."
  value       = module.west2_security_vpc.pa_mgmt_private_ips
}

output "east1_gwlb_arn" {
  description = "us-east-1 Gateway Load Balancer ARN."
  value       = module.east1_security_vpc.gwlb_arn
}

output "west2_gwlb_arn" {
  description = "us-west-2 Gateway Load Balancer ARN."
  value       = module.west2_security_vpc.gwlb_arn
}

# ── Workload VPCs – us-east-1 ─────────────────────────────────────────────────
output "east1_workload_vpc_ids" {
  description = "Map of us-east-1 workload VPC names to VPC IDs."
  value = {
    for k, v in module.east1_workload_vpcs : k => v.vpc_id
  }
}

output "east1_workload_vpc_cidrs" {
  description = "Map of us-east-1 workload VPC names to CIDR blocks."
  value = {
    for k, v in module.east1_workload_vpcs : k => v.vpc_cidr
  }
}

output "east1_workload_tgw_attachment_ids" {
  description = "Map of us-east-1 workload VPC names to TGW attachment IDs."
  value = {
    for k, v in module.east1_workload_vpcs : k => v.tgw_attachment_id
  }
}

# ── Workload VPCs – us-west-2 ─────────────────────────────────────────────────
output "west2_workload_vpc_ids" {
  description = "Map of us-west-2 workload VPC names to VPC IDs."
  value = {
    for k, v in module.west2_workload_vpcs : k => v.vpc_id
  }
}

output "west2_workload_vpc_cidrs" {
  description = "Map of us-west-2 workload VPC names to CIDR blocks."
  value = {
    for k, v in module.west2_workload_vpcs : k => v.vpc_cidr
  }
}

output "west2_workload_tgw_attachment_ids" {
  description = "Map of us-west-2 workload VPC names to TGW attachment IDs."
  value = {
    for k, v in module.west2_workload_vpcs : k => v.tgw_attachment_id
  }
}
