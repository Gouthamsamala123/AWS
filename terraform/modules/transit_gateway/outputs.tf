###############################################################################
# modules/transit_gateway/outputs.tf
###############################################################################

output "tgw_id" {
  description = "Transit Gateway ID."
  value       = aws_ec2_transit_gateway.this.id
}

output "tgw_arn" {
  description = "Transit Gateway ARN."
  value       = aws_ec2_transit_gateway.this.arn
}

output "spoke_rt_id" {
  description = "ID of the Spoke Route Table (attached to workload VPC attachments)."
  value       = aws_ec2_transit_gateway_route_table.spoke_rt.id
}

output "security_rt_id" {
  description = "ID of the Security Route Table (attached to the Security VPC attachment)."
  value       = aws_ec2_transit_gateway_route_table.security_rt.id
}

output "peering_rt_id" {
  description = "ID of the Peering Route Table (attached to the TGW peering attachment)."
  value       = aws_ec2_transit_gateway_route_table.peering_rt.id
}
