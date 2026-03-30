###############################################################################
# modules/security_vpc/outputs.tf
###############################################################################

output "vpc_id" {
  description = "Security VPC ID."
  value       = aws_vpc.this.id
}

output "vpc_cidr" {
  description = "Security VPC CIDR block."
  value       = aws_vpc.this.cidr_block
}

output "tgw_attachment_id" {
  description = "Transit Gateway VPC attachment ID for the Security VPC."
  value       = aws_ec2_transit_gateway_vpc_attachment.this.id
}

output "internet_gateway_id" {
  description = "Internet Gateway ID."
  value       = aws_internet_gateway.this.id
}

output "nat_gateway_ids" {
  description = "NAT Gateway IDs (az1, az2)."
  value       = aws_nat_gateway.this[*].id
}

output "public_subnet_ids" {
  description = "Public subnet IDs (az1, az2)."
  value       = aws_subnet.public[*].id
}

output "gwlbe_subnet_ids" {
  description = "GWLB Endpoint subnet IDs (az1, az2)."
  value       = aws_subnet.gwlbe[*].id
}

output "appliance_subnet_ids" {
  description = "Appliance subnet IDs (az1, az2) – hosts GWLB and PA firewalls."
  value       = aws_subnet.appliance[*].id
}

output "mgmt_subnet_ids" {
  description = "Management subnet IDs (az1, az2) – PA management interfaces."
  value       = aws_subnet.mgmt[*].id
}

output "tgw_attach_subnet_ids" {
  description = "TGW attachment subnet IDs (az1, az2)."
  value       = aws_subnet.tgw_attach[*].id
}

output "gwlb_arn" {
  description = "Gateway Load Balancer ARN."
  value       = aws_lb.gwlb.arn
}

output "gwlb_endpoint_service_id" {
  description = "GWLB VPC Endpoint Service ID."
  value       = aws_vpc_endpoint_service.gwlb_eps.id
}

output "gwlbe_ids" {
  description = "GWLB Endpoint IDs (az1, az2)."
  value       = aws_vpc_endpoint.gwlbe[*].id
}

output "pa_instance_ids" {
  description = "Palo Alto firewall EC2 instance IDs (pa1, pa2)."
  value       = aws_instance.palo_alto[*].id
}

output "pa_mgmt_eni_ids" {
  description = "Palo Alto management ENI IDs (pa1, pa2)."
  value       = aws_network_interface.pa_mgmt[*].id
}

output "pa_data_eni_ids" {
  description = "Palo Alto data ENI IDs (pa1, pa2) – GWLB targets."
  value       = aws_network_interface.pa_data[*].id
}

output "pa_mgmt_private_ips" {
  description = "Palo Alto management interface private IPs (pa1, pa2)."
  value       = aws_network_interface.pa_mgmt[*].private_ip
}

output "pa_data_private_ips" {
  description = "Palo Alto data interface private IPs (pa1, pa2)."
  value       = aws_network_interface.pa_data[*].private_ip
}

output "public_rt_id" {
  description = "Public route table ID."
  value       = aws_route_table.public_rt.id
}

output "gwlbe_rt_ids" {
  description = "GWLB Endpoint route table IDs (az1, az2)."
  value       = aws_route_table.gwlbe_rt[*].id
}

output "appliance_rt_id" {
  description = "Appliance route table ID."
  value       = aws_route_table.appliance_rt.id
}

output "mgmt_rt_id" {
  description = "Management route table ID."
  value       = aws_route_table.mgmt_rt.id
}

output "tgw_attach_rt_ids" {
  description = "TGW attachment route table IDs (az1, az2)."
  value       = aws_route_table.tgw_attach_rt[*].id
}

output "igw_ingress_rt_id" {
  description = "IGW edge (ingress) route table ID."
  value       = aws_route_table.igw_ingress_rt.id
}
