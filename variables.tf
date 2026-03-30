################################################################################
# Transit Gateway — Variables
################################################################################

variable "tgw_name" {
  description = "Name tag applied to the Transit Gateway and all child resources"
  type        = string
}

variable "tgw_description" {
  description = "Human-readable description for the Transit Gateway"
  type        = string
  default     = "Managed by Terraform"
}

variable "amazon_side_asn" {
  description = "BGP ASN for the AWS side of all VPN connections (64512-65534 private, or 4200000000-4294967294)"
  type        = number
  default     = 64512
}

variable "auto_accept_shared_attachments" {
  description = "Auto-accept cross-account VPC attachment requests"
  type        = string
  default     = "disable"
}

variable "default_route_table_association" {
  description = "Associate new attachments with the TGW default route table"
  type        = string
  default     = "disable"
}

variable "default_route_table_propagation" {
  description = "Propagate routes into the TGW default route table"
  type        = string
  default     = "disable"
}

variable "dns_support" {
  description = "Enable DNS resolution across VPC attachments"
  type        = string
  default     = "enable"
}

variable "vpn_ecmp_support" {
  description = "Enable Equal-Cost Multipath (ECMP) across multiple VPN tunnels"
  type        = string
  default     = "enable"
}

variable "multicast_support" {
  description = "Enable multicast routing (cannot be changed after creation)"
  type        = string
  default     = "disable"
}

################################################################################
# VPC Attachments
################################################################################

variable "vpc_attachments" {
  description = "Map of VPC attachments to create. Each key is a logical name."
  type        = map(any)
  default     = {}
}

################################################################################
# Customer Gateways / BGP peers
################################################################################

variable "customer_gateways" {
  description = "Map of on-prem BGP peers and VPN connections to create. Each key is a site name."
  type        = map(any)
  default     = {}
}

################################################################################
# Routing
################################################################################

variable "blackhole_routes" {
  description = "Map of CIDR prefixes to drop at the spoke route table"
  type        = map(string)
  default     = {}
}

################################################################################
# Tags
################################################################################

variable "tags" {
  description = "Common tags applied to all resources"
  type        = map(string)
  default     = {}
}
