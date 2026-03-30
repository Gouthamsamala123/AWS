###############################################################################
# main.tf  –  Root module
#
# Instantiation order (Terraform resolves this via dependency graph):
#   1. Transit Gateways (east-1 & west-2)
#   2. Security VPCs   (east-1 & west-2)  → attach to respective TGWs
#   3. Workload VPCs   (east-1 & west-2)  → attach to respective TGWs
#   4. TGW Peering     (east-1 ↔ west-2)
#   5. TGW Route Tables (tgw_routes.tf)   → associations, propagations, routes
###############################################################################

###############################################################################
# 1. Transit Gateways
###############################################################################

module "east1_tgw" {
  source = "./modules/transit_gateway"

  providers = {
    aws = aws.east1
  }

  name            = "${var.project}-east1-tgw"
  amazon_side_asn = var.east1_tgw_asn
  tags            = local.common_tags
}

module "west2_tgw" {
  source = "./modules/transit_gateway"

  providers = {
    aws = aws.west2
  }

  name            = "${var.project}-west2-tgw"
  amazon_side_asn = var.west2_tgw_asn
  tags            = local.common_tags
}

###############################################################################
# 2. Security VPCs (one per region)
###############################################################################

module "east1_security_vpc" {
  source = "./modules/security_vpc"

  providers = {
    aws = aws.east1
  }

  vpc_name           = "${var.project}-east1-security-vpc"
  vpc_cidr           = local.east1_security_vpc_cidr
  azs                = var.east1_azs
  tgw_id             = module.east1_tgw.tgw_id
  spoke_cidrs        = local.east1_spoke_cidrs
  cross_region_cidrs = local.west2_spoke_cidrs
  pa_ami_id          = var.pa_ami_east1
  pa_instance_type   = var.pa_instance_type
  pa_key_name        = var.pa_key_name_east1
  pa_mgmt_allowed_cidrs = var.pa_mgmt_allowed_cidrs
  tags               = local.common_tags
}

module "west2_security_vpc" {
  source = "./modules/security_vpc"

  providers = {
    aws = aws.west2
  }

  vpc_name           = "${var.project}-west2-security-vpc"
  vpc_cidr           = local.west2_security_vpc_cidr
  azs                = var.west2_azs
  tgw_id             = module.west2_tgw.tgw_id
  spoke_cidrs        = local.west2_spoke_cidrs
  cross_region_cidrs = local.east1_spoke_cidrs
  pa_ami_id          = var.pa_ami_west2
  pa_instance_type   = var.pa_instance_type
  pa_key_name        = var.pa_key_name_west2
  pa_mgmt_allowed_cidrs = var.pa_mgmt_allowed_cidrs
  tags               = local.common_tags
}

###############################################################################
# 3. Workload VPCs – us-east-1 (9 SAP VPCs)
###############################################################################

module "east1_workload_vpcs" {
  source   = "./modules/workload_vpc"
  for_each = local.east1_workload_vpcs

  providers = {
    aws = aws.east1
  }

  vpc_name   = "${var.project}-${each.key}"
  vpc_cidr   = each.value.cidr
  azs        = var.east1_azs
  tgw_id     = module.east1_tgw.tgw_id
  sap_system = each.value.system
  tags = merge(local.common_tags, {
    SAPPurpose = each.value.purpose
  })
}

###############################################################################
# 4. Workload VPCs – us-west-2 (4 SAP VPCs)
###############################################################################

module "west2_workload_vpcs" {
  source   = "./modules/workload_vpc"
  for_each = local.west2_workload_vpcs

  providers = {
    aws = aws.west2
  }

  vpc_name   = "${var.project}-${each.key}"
  vpc_cidr   = each.value.cidr
  azs        = var.west2_azs
  tgw_id     = module.west2_tgw.tgw_id
  sap_system = each.value.system
  tags = merge(local.common_tags, {
    SAPPurpose = each.value.purpose
  })
}

###############################################################################
# 5. Cross-region TGW Peering (us-east-1 ↔ us-west-2)
###############################################################################

module "tgw_peering" {
  source = "./modules/tgw_peering"

  providers = {
    aws.requester = aws.east1
    aws.accepter  = aws.west2
  }

  requester_tgw_id = module.east1_tgw.tgw_id
  accepter_tgw_id  = module.west2_tgw.tgw_id
  accepter_region  = "us-west-2"
  tags             = local.common_tags
}
