###############################################################################
# modules/tgw_peering/main.tf
#
# Cross-region Transit Gateway peering between us-east-1 and us-west-2.
#
# The module uses two provider aliases:
#   aws.requester  – us-east-1 (creates the peering attachment)
#   aws.accepter   – us-west-2 (accepts the peering attachment)
#
# Usage in root module:
#   module "tgw_peering" {
#     source = "./modules/tgw_peering"
#     providers = {
#       aws.requester = aws.east1
#       aws.accepter  = aws.west2
#     }
#     ...
#   }
###############################################################################

terraform {
  required_providers {
    aws = {
      source                = "hashicorp/aws"
      version               = "~> 5.0"
      configuration_aliases = [aws.requester, aws.accepter]
    }
  }
}

# ── Peering Attachment (created in us-east-1 TGW) ────────────────────────────
resource "aws_ec2_transit_gateway_peering_attachment" "this" {
  provider = aws.requester

  transit_gateway_id      = var.requester_tgw_id
  peer_transit_gateway_id = var.accepter_tgw_id
  peer_region             = var.accepter_region

  tags = merge(var.tags, {
    Name = "tgw-peering-east1-to-west2"
    Side = "requester"
  })
}

# ── Accept Peering (in us-west-2) ─────────────────────────────────────────────
resource "aws_ec2_transit_gateway_peering_attachment_accepter" "this" {
  provider = aws.accepter

  transit_gateway_attachment_id = aws_ec2_transit_gateway_peering_attachment.this.id

  tags = merge(var.tags, {
    Name = "tgw-peering-west2-from-east1"
    Side = "accepter"
  })
}
