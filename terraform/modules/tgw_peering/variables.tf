###############################################################################
# modules/tgw_peering/variables.tf
###############################################################################

variable "requester_tgw_id" {
  description = "Transit Gateway ID of the requester (initiating) side (us-east-1)."
  type        = string
}

variable "accepter_tgw_id" {
  description = "Transit Gateway ID of the accepter side (us-west-2)."
  type        = string
}

variable "accepter_region" {
  description = "AWS region of the accepter TGW (us-west-2)."
  type        = string
  default     = "us-west-2"
}

variable "tags" {
  description = "Tags applied to peering attachment resources."
  type        = map(string)
  default     = {}
}
