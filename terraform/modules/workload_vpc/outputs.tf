###############################################################################
# modules/workload_vpc/outputs.tf
###############################################################################

output "vpc_id" {
  description = "VPC ID."
  value       = aws_vpc.this.id
}

output "vpc_cidr" {
  description = "VPC CIDR block."
  value       = aws_vpc.this.cidr_block
}

output "tgw_attachment_id" {
  description = "Transit Gateway VPC attachment ID."
  value       = aws_ec2_transit_gateway_vpc_attachment.this.id
}

output "sap_app_subnet_ids" {
  description = "List of SAP Application subnet IDs (az1, az2)."
  value       = aws_subnet.sap_app[*].id
}

output "sap_db_subnet_ids" {
  description = "List of SAP HANA database subnet IDs (az1, az2)."
  value       = aws_subnet.sap_db[*].id
}

output "sap_web_subnet_ids" {
  description = "List of SAP Web Dispatcher subnet IDs (az1, az2)."
  value       = aws_subnet.sap_web[*].id
}

output "mgmt_subnet_ids" {
  description = "List of management subnet IDs (az1, az2)."
  value       = aws_subnet.mgmt[*].id
}

output "tgw_attach_subnet_ids" {
  description = "List of TGW attachment subnet IDs (az1, az2)."
  value       = aws_subnet.tgw_attach[*].id
}

output "sap_app_rt_id" {
  description = "SAP Application route table ID."
  value       = aws_route_table.sap_app_rt.id
}

output "sap_db_rt_id" {
  description = "SAP Database route table ID."
  value       = aws_route_table.sap_db_rt.id
}

output "sap_web_rt_id" {
  description = "SAP Web route table ID."
  value       = aws_route_table.sap_web_rt.id
}

output "mgmt_rt_id" {
  description = "Management route table ID."
  value       = aws_route_table.mgmt_rt.id
}

output "tgw_attach_rt_id" {
  description = "TGW attachment route table ID."
  value       = aws_route_table.tgw_attach_rt.id
}
