###############################################################################
# modules/transit_gateway/variables.tf
###############################################################################

variable "name" {
  description = "Base name for the Transit Gateway and associated route tables."
  type        = string
}

variable "amazon_side_asn" {
  description = "BGP ASN for this Transit Gateway."
  type        = number
  default     = 64512
}

variable "tags" {
  description = "Additional tags to merge onto all resources."
  type        = map(string)
  default     = {}
}
