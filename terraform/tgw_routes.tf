###############################################################################
# tgw_routes.tf  –  Transit Gateway route table associations, propagations,
#                   and static routes for BOTH regions.
#
# Traffic inspection model
# ─────────────────────────────────────────────────────────────────────────────
#
#  East-West (Spoke A → Spoke B, same region):
#    Spoke A → TGW [spoke-rt: default → Security VPC attach]
#    → Security VPC (tgw-attach-rt → GWLBe → PA inspection → GWLBe)
#    → gwlbe-rt: Spoke B CIDR → TGW [security-rt: propagated → Spoke B attach]
#    → Spoke B
#
#  North-South (Spoke → Internet):
#    Spoke → TGW [spoke-rt] → Security VPC → GWLBe → PA inspection
#    → gwlbe-rt: 0.0.0.0/0 → NAT GW → Internet
#
#  Cross-Region (East-1 Spoke → West-2 Spoke):
#    East-1 Spoke → TGW-E1 [spoke-rt] → Security VPC E1 → PA inspection
#    → TGW-E1 [security-rt: West-2 CIDRs → peering attach]
#    → TGW-W2 [peering-rt: default → Security VPC W2 attach]
#    → Security VPC W2 → PA inspection → TGW-W2 [security-rt: propagated → Spoke W2]
#    → West-2 Spoke
#
# TGW Route Table Design
# ─────────────────────────────────────────────────────────────────────────────
#  spoke-rt     – All workload VPC attachments
#                 Static: 0.0.0.0/0 → Security VPC attachment
#                 (no propagations – forces all traffic through Security VPC)
#
#  security-rt  – Security VPC attachment
#                 Propagations: all spoke VPC attachments (learns spoke CIDRs)
#                 Static: West-2 CIDRs → peering attachment (cross-region)
#
#  peering-rt   – TGW peering attachment
#                 Static: 0.0.0.0/0 → Security VPC attachment
#                 (all inbound cross-region traffic is inspected)
###############################################################################

###############################################################################
# us-east-1 TGW Route Tables
###############################################################################

# ── spoke-rt: Associate all east-1 workload VPC attachments ──────────────────
resource "aws_ec2_transit_gateway_route_table_association" "east1_spoke_assoc" {
  provider = aws.east1

  for_each = module.east1_workload_vpcs

  transit_gateway_attachment_id  = each.value.tgw_attachment_id
  transit_gateway_route_table_id = module.east1_tgw.spoke_rt_id
}

# spoke-rt: Default route → Security VPC forces ALL spoke traffic for inspection
resource "aws_ec2_transit_gateway_route" "east1_spoke_default" {
  provider = aws.east1

  transit_gateway_route_table_id = module.east1_tgw.spoke_rt_id
  destination_cidr_block         = "0.0.0.0/0"
  transit_gateway_attachment_id  = module.east1_security_vpc.tgw_attachment_id
}

# ── security-rt: Associate Security VPC attachment ───────────────────────────
resource "aws_ec2_transit_gateway_route_table_association" "east1_security_assoc" {
  provider = aws.east1

  transit_gateway_attachment_id  = module.east1_security_vpc.tgw_attachment_id
  transit_gateway_route_table_id = module.east1_tgw.security_rt_id
}

# security-rt: Propagate all spoke VPC CIDRs so Security VPC can return
# post-inspection traffic directly to the correct spoke VPC.
resource "aws_ec2_transit_gateway_route_table_propagation" "east1_security_spoke_prop" {
  provider = aws.east1

  for_each = module.east1_workload_vpcs

  transit_gateway_attachment_id  = each.value.tgw_attachment_id
  transit_gateway_route_table_id = module.east1_tgw.security_rt_id
}

# security-rt: Cross-region static routes → TGW peering attachment
# West-2 spoke CIDRs (cross-region traffic routed to peering after inspection)
resource "aws_ec2_transit_gateway_route" "east1_security_to_west2" {
  provider = aws.east1

  for_each = toset(local.west2_spoke_cidrs)

  transit_gateway_route_table_id = module.east1_tgw.security_rt_id
  destination_cidr_block         = each.value
  transit_gateway_attachment_id  = module.tgw_peering.peering_attachment_id
}

# security-rt: West-2 Security VPC CIDR → TGW peering
resource "aws_ec2_transit_gateway_route" "east1_security_to_west2_sec" {
  provider = aws.east1

  transit_gateway_route_table_id = module.east1_tgw.security_rt_id
  destination_cidr_block         = local.west2_security_vpc_cidr
  transit_gateway_attachment_id  = module.tgw_peering.peering_attachment_id
}

# ── peering-rt: Associate TGW peering attachment ──────────────────────────────
resource "aws_ec2_transit_gateway_route_table_association" "east1_peering_assoc" {
  provider = aws.east1

  transit_gateway_attachment_id  = module.tgw_peering.peering_attachment_id
  transit_gateway_route_table_id = module.east1_tgw.peering_rt_id
}

# peering-rt: All inbound cross-region traffic → Security VPC for inspection
resource "aws_ec2_transit_gateway_route" "east1_peering_default" {
  provider = aws.east1

  transit_gateway_route_table_id = module.east1_tgw.peering_rt_id
  destination_cidr_block         = "0.0.0.0/0"
  transit_gateway_attachment_id  = module.east1_security_vpc.tgw_attachment_id
}

###############################################################################
# us-west-2 TGW Route Tables
###############################################################################

# ── spoke-rt: Associate all west-2 workload VPC attachments ──────────────────
resource "aws_ec2_transit_gateway_route_table_association" "west2_spoke_assoc" {
  provider = aws.west2

  for_each = module.west2_workload_vpcs

  transit_gateway_attachment_id  = each.value.tgw_attachment_id
  transit_gateway_route_table_id = module.west2_tgw.spoke_rt_id
}

# spoke-rt: Default route → Security VPC
resource "aws_ec2_transit_gateway_route" "west2_spoke_default" {
  provider = aws.west2

  transit_gateway_route_table_id = module.west2_tgw.spoke_rt_id
  destination_cidr_block         = "0.0.0.0/0"
  transit_gateway_attachment_id  = module.west2_security_vpc.tgw_attachment_id
}

# ── security-rt: Associate Security VPC attachment ───────────────────────────
resource "aws_ec2_transit_gateway_route_table_association" "west2_security_assoc" {
  provider = aws.west2

  transit_gateway_attachment_id  = module.west2_security_vpc.tgw_attachment_id
  transit_gateway_route_table_id = module.west2_tgw.security_rt_id
}

# security-rt: Propagate all west-2 spoke VPC CIDRs
resource "aws_ec2_transit_gateway_route_table_propagation" "west2_security_spoke_prop" {
  provider = aws.west2

  for_each = module.west2_workload_vpcs

  transit_gateway_attachment_id  = each.value.tgw_attachment_id
  transit_gateway_route_table_id = module.west2_tgw.security_rt_id
}

# security-rt: Cross-region static routes → TGW peering
resource "aws_ec2_transit_gateway_route" "west2_security_to_east1" {
  provider = aws.west2

  for_each = toset(local.east1_spoke_cidrs)

  transit_gateway_route_table_id = module.west2_tgw.security_rt_id
  destination_cidr_block         = each.value
  transit_gateway_attachment_id  = module.tgw_peering.peering_attachment_id
}

# security-rt: East-1 Security VPC CIDR → TGW peering
resource "aws_ec2_transit_gateway_route" "west2_security_to_east1_sec" {
  provider = aws.west2

  transit_gateway_route_table_id = module.west2_tgw.security_rt_id
  destination_cidr_block         = local.east1_security_vpc_cidr
  transit_gateway_attachment_id  = module.tgw_peering.peering_attachment_id
}

# ── peering-rt: Associate TGW peering attachment ──────────────────────────────
resource "aws_ec2_transit_gateway_route_table_association" "west2_peering_assoc" {
  provider = aws.west2

  transit_gateway_attachment_id  = module.tgw_peering.peering_attachment_id
  transit_gateway_route_table_id = module.west2_tgw.peering_rt_id
}

# peering-rt: All inbound cross-region traffic → Security VPC for inspection
resource "aws_ec2_transit_gateway_route" "west2_peering_default" {
  provider = aws.west2

  transit_gateway_route_table_id = module.west2_tgw.peering_rt_id
  destination_cidr_block         = "0.0.0.0/0"
  transit_gateway_attachment_id  = module.west2_security_vpc.tgw_attachment_id
}
