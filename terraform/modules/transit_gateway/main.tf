###############################################################################
# modules/transit_gateway/main.tf
#
# Creates:
#   - Transit Gateway
#   - Three route tables:
#       spoke-rt    – associated with all workload (spoke) VPC attachments
#       security-rt – associated with the Security VPC attachment
#       peering-rt  – associated with the TGW peering attachment
#
# Route table associations, propagations, and static routes are managed from
# the root module (tgw_routes.tf) after all VPC attachments are created.
###############################################################################

resource "aws_ec2_transit_gateway" "this" {
  description                     = "${var.name} Transit Gateway for SAP workloads"
  amazon_side_asn                 = var.amazon_side_asn
  auto_accept_shared_attachments  = "disable"
  default_route_table_association = "disable" # We manage route tables explicitly
  default_route_table_propagation = "disable"
  dns_support                     = "enable"
  vpn_ecmp_support                = "enable"
  multicast_support               = "disable"

  tags = merge(var.tags, {
    Name = var.name
  })
}

# ── Spoke Route Table ─────────────────────────────────────────────────────────
# Associated with all workload (spoke) VPC TGW attachments.
# Default route → Security VPC attachment forces all spoke traffic through the
# Palo Alto firewalls for inspection before reaching any destination.
resource "aws_ec2_transit_gateway_route_table" "spoke_rt" {
  transit_gateway_id = aws_ec2_transit_gateway.this.id

  tags = merge(var.tags, {
    Name = "${var.name}-spoke-rt"
    Role = "spoke-traffic-inspection"
  })
}

# ── Security Route Table ──────────────────────────────────────────────────────
# Associated with the Security VPC TGW attachment.
# Propagates spoke VPC routes so post-inspection traffic is forwarded correctly
# back to the originating or destination spoke. Also carries cross-region static
# routes pointing to the TGW peering attachment.
resource "aws_ec2_transit_gateway_route_table" "security_rt" {
  transit_gateway_id = aws_ec2_transit_gateway.this.id

  tags = merge(var.tags, {
    Name = "${var.name}-security-rt"
    Role = "post-inspection-forwarding"
  })
}

# ── Peering Route Table ───────────────────────────────────────────────────────
# Associated with the TGW peering attachment (inter-region).
# Routes inbound cross-region traffic to the Security VPC for inspection before
# forwarding to the local spoke VPCs.
resource "aws_ec2_transit_gateway_route_table" "peering_rt" {
  transit_gateway_id = aws_ec2_transit_gateway.this.id

  tags = merge(var.tags, {
    Name = "${var.name}-peering-rt"
    Role = "cross-region-inspection"
  })
}
