###############################################################################
# variables.tf
# Input variables for the SAP multi-region AWS infrastructure
###############################################################################

variable "project" {
  description = "Project name; used in all resource names and tags."
  type        = string
  default     = "sap-infra"
}

variable "environment" {
  description = "Deployment environment label (prod | nonprod | dev)."
  type        = string
  default     = "prod"
}

variable "owner" {
  description = "Team or individual responsible for these resources."
  type        = string
  default     = "sap-platform-team"
}

# ── Availability Zones ────────────────────────────────────────────────────────
variable "east1_azs" {
  description = "List of availability zones to use in us-east-1 (exactly 2)."
  type        = list(string)
  default     = ["us-east-1a", "us-east-1b"]
}

variable "west2_azs" {
  description = "List of availability zones to use in us-west-2 (exactly 2)."
  type        = list(string)
  default     = ["us-west-2a", "us-west-2b"]
}

# ── Palo Alto VM-Series AMIs ──────────────────────────────────────────────────
# Obtain the current AMI IDs from AWS Marketplace (Palo Alto VM-Series BYOL or PAYG).
# Search: https://aws.amazon.com/marketplace/pp/prodview-xxxxxxxxx
variable "pa_ami_east1" {
  description = "Palo Alto VM-Series AMI ID for us-east-1 (from AWS Marketplace)."
  type        = string
  # Example (update to the current PAN-OS 11.x BYOL AMI for us-east-1):
  default = "ami-0123456789abcdef0"
}

variable "pa_ami_west2" {
  description = "Palo Alto VM-Series AMI ID for us-west-2 (from AWS Marketplace)."
  type        = string
  default     = "ami-0fedcba9876543210"
}

variable "pa_instance_type" {
  description = "EC2 instance type for the Palo Alto VM-Series firewalls."
  type        = string
  default     = "m5.2xlarge" # Supports up to ~5 Gbps; use c5n.4xlarge for higher throughput
}

variable "pa_key_name_east1" {
  description = "Name of the EC2 Key Pair for Palo Alto management access in us-east-1."
  type        = string
  default     = "sap-pa-east1-keypair"
}

variable "pa_key_name_west2" {
  description = "Name of the EC2 Key Pair for Palo Alto management access in us-west-2."
  type        = string
  default     = "sap-pa-west2-keypair"
}

variable "pa_mgmt_allowed_cidrs" {
  description = "Source CIDRs permitted to reach Palo Alto management interfaces (HTTPS 443, SSH 22)."
  type        = list(string)
  default     = ["10.0.0.0/8"] # Restrict to your management network in production
}

# ── TGW BGP ASNs ─────────────────────────────────────────────────────────────
variable "east1_tgw_asn" {
  description = "BGP ASN for the Transit Gateway in us-east-1."
  type        = number
  default     = 64512
}

variable "west2_tgw_asn" {
  description = "BGP ASN for the Transit Gateway in us-west-2."
  type        = number
  default     = 64513
}
