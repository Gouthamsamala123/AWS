###############################################################################
# modules/workload_vpc/variables.tf
###############################################################################

variable "vpc_name" {
  description = "Unique name for this workload VPC (used in all resource names)."
  type        = string
}

variable "vpc_cidr" {
  description = "IPv4 CIDR block for the VPC (must be a /16)."
  type        = string
}

variable "azs" {
  description = "List of exactly two availability zones for subnet placement."
  type        = list(string)
  validation {
    condition     = length(var.azs) == 2
    error_message = "Exactly two availability zones must be provided."
  }
}

variable "tgw_id" {
  description = "Transit Gateway ID to attach this VPC to."
  type        = string
}

variable "sap_system" {
  description = "SAP system description (used in tags, e.g. 'SAP ERP / S4HANA Production')."
  type        = string
  default     = "SAP Workload"
}

variable "tags" {
  description = "Additional tags merged onto all resources."
  type        = map(string)
  default     = {}
}
