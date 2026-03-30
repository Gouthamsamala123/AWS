###############################################################################
# modules/security_vpc/variables.tf
###############################################################################

variable "vpc_name" {
  description = "Name for the Security VPC and its child resources."
  type        = string
}

variable "vpc_cidr" {
  description = "IPv4 CIDR block for the Security VPC (must be a /16)."
  type        = string
}

variable "azs" {
  description = "List of exactly two availability zones."
  type        = list(string)
  validation {
    condition     = length(var.azs) == 2
    error_message = "Exactly two availability zones must be provided."
  }
}

variable "tgw_id" {
  description = "Transit Gateway ID to attach the Security VPC to."
  type        = string
}

variable "spoke_cidrs" {
  description = <<-EOT
    List of all spoke (workload) VPC CIDRs in this region.
    Used to create post-inspection return routes in the GWLB Endpoint route table.
  EOT
  type        = list(string)
}

variable "cross_region_cidrs" {
  description = <<-EOT
    List of CIDRs belonging to the remote region (used for cross-region routing
    via TGW peering in the GWLB Endpoint route table).
  EOT
  type        = list(string)
  default     = []
}

variable "pa_ami_id" {
  description = "AMI ID for the Palo Alto VM-Series firewall (from AWS Marketplace)."
  type        = string
}

variable "pa_instance_type" {
  description = "EC2 instance type for the Palo Alto VM-Series firewalls."
  type        = string
  default     = "m5.2xlarge"
}

variable "pa_key_name" {
  description = "EC2 Key Pair name used for Palo Alto management access."
  type        = string
}

variable "pa_mgmt_allowed_cidrs" {
  description = "Source CIDRs allowed to reach the PA management interfaces (HTTPS 443, SSH 22)."
  type        = list(string)
  default     = ["10.0.0.0/8"]
}

variable "tags" {
  description = "Additional tags merged onto all resources."
  type        = map(string)
  default     = {}
}
