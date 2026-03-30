###############################################################################
# modules/tgw_peering/outputs.tf
###############################################################################

output "peering_attachment_id" {
  description = "TGW peering attachment ID (visible in both regions under the same ID)."
  value       = aws_ec2_transit_gateway_peering_attachment.this.id
}

output "peering_attachment_state" {
  description = "Current state of the TGW peering attachment."
  value       = aws_ec2_transit_gateway_peering_attachment_accepter.this.state
}
