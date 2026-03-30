################################################################################
# Transit Gateway
################################################################################

resource "aws_ec2_transit_gateway" "this" {
  description                     = var.tgw_description
  amazon_side_asn                 = var.amazon_side_asn
  auto_accept_shared_attachments  = var.auto_accept_shared_attachments
  default_route_table_association = var.default_route_table_association
  default_route_table_propagation = var.default_route_table_propagation
  dns_support                     = var.dns_support
  vpn_ecmp_support                = var.vpn_ecmp_support
  multicast_support               = var.multicast_support

  tags = merge(var.tags, {
    Name = var.tgw_name
  })
}

################################################################################
# Transit Gateway Route Tables
################################################################################

# Spoke route table — for VPC attachments
resource "aws_ec2_transit_gateway_route_table" "spoke" {
  transit_gateway_id = aws_ec2_transit_gateway.this.id

  tags = merge(var.tags, {
    Name = "${var.tgw_name}-spoke-rt"
  })
}

# Edge/hybrid route table — for VPN and Direct Connect attachments
resource "aws_ec2_transit_gateway_route_table" "edge" {
  transit_gateway_id = aws_ec2_transit_gateway.this.id

  tags = merge(var.tags, {
    Name = "${var.tgw_name}-edge-rt"
  })
}

################################################################################
# VPC Attachments
################################################################################

resource "aws_ec2_transit_gateway_vpc_attachment" "this" {
  for_each = var.vpc_attachments

  transit_gateway_id                              = aws_ec2_transit_gateway.this.id
  vpc_id                                          = each.value.vpc_id
  subnet_ids                                      = each.value.subnet_ids
  dns_support                                     = lookup(each.value, "dns_support", "enable")
  ipv6_support                                    = lookup(each.value, "ipv6_support", "disable")
  transit_gateway_default_route_table_association = false
  transit_gateway_default_route_table_propagation = false
  appliance_mode_support                          = lookup(each.value, "appliance_mode_support", "disable")

  tags = merge(var.tags, {
    Name = "${var.tgw_name}-${each.key}-attach"
  })
}

resource "aws_ec2_transit_gateway_route_table_association" "spoke" {
  for_each = var.vpc_attachments
  transit_gateway_attachment_id  = aws_ec2_transit_gateway_vpc_attachment.this[each.key].id
  transit_gateway_route_table_id = aws_ec2_transit_gateway_route_table.spoke.id
}

resource "aws_ec2_transit_gateway_route_table_propagation" "vpc_to_edge" {
  for_each = var.vpc_attachments
  transit_gateway_attachment_id  = aws_ec2_transit_gateway_vpc_attachment.this[each.key].id
  transit_gateway_route_table_id = aws_ec2_transit_gateway_route_table.edge.id
}

################################################################################
# Customer Gateways
################################################################################

resource "aws_customer_gateway" "this" {
  for_each    = var.customer_gateways
  bgp_asn     = each.value.bgp_asn
  ip_address  = each.value.ip_address
  type        = "ipsec.1"
  device_name = lookup(each.value, "device_name", null)
  tags = merge(var.tags, { Name = "${var.tgw_name}-cgw-${each.key}" })
}

################################################################################
# VPN Connections with BGP
################################################################################

resource "aws_vpn_connection" "this" {
  for_each                 = var.customer_gateways
  transit_gateway_id       = aws_ec2_transit_gateway.this.id
  customer_gateway_id      = aws_customer_gateway.this[each.key].id
  type                     = "ipsec.1"
  static_routes_only       = false
  enable_acceleration      = lookup(each.value, "enable_acceleration", false)
  local_ipv4_network_cidr  = lookup(each.value, "local_ipv4_network_cidr", "0.0.0.0/0")
  remote_ipv4_network_cidr = lookup(each.value, "remote_ipv4_network_cidr", "0.0.0.0/0")
  tunnel1_inside_cidr                  = lookup(each.value, "tunnel1_inside_cidr", null)
  tunnel1_preshared_key                = lookup(each.value, "tunnel1_preshared_key", null)
  tunnel1_ike_versions                 = lookup(each.value, "tunnel1_ike_versions", ["ikev2"])
  tunnel1_phase1_dh_group_numbers      = lookup(each.value, "tunnel1_phase1_dh_group_numbers", [19])
  tunnel1_phase1_encryption_algorithms = lookup(each.value, "tunnel1_phase1_encryption_algorithms", ["AES256-GCM-16"])
  tunnel1_phase1_integrity_algorithms  = lookup(each.value, "tunnel1_phase1_integrity_algorithms", ["SHA2-256"])
  tunnel1_phase2_dh_group_numbers      = lookup(each.value, "tunnel1_phase2_dh_group_numbers", [19])
  tunnel1_phase2_encryption_algorithms = lookup(each.value, "tunnel1_phase2_encryption_algorithms", ["AES256-GCM-16"])
  tunnel1_phase2_integrity_algorithms  = lookup(each.value, "tunnel1_phase2_integrity_algorithms", ["SHA2-256"])
  tunnel1_startup_action               = lookup(each.value, "tunnel1_startup_action", "start")
  tunnel1_dpd_timeout_action           = lookup(each.value, "tunnel1_dpd_timeout_action", "restart")
  tunnel2_inside_cidr                  = lookup(each.value, "tunnel2_inside_cidr", null)
  tunnel2_preshared_key                = lookup(each.value, "tunnel2_preshared_key", null)
  tunnel2_ike_versions                 = lookup(each.value, "tunnel2_ike_versions", ["ikev2"])
  tunnel2_phase1_dh_group_numbers      = lookup(each.value, "tunnel2_phase1_dh_group_numbers", [19])
  tunnel2_phase1_encryption_algorithms = lookup(each.value, "tunnel2_phase1_encryption_algorithms", ["AES256-GCM-16"])
  tunnel2_phase1_integrity_algorithms  = lookup(each.value, "tunnel2_phase1_integrity_algorithms", ["SHA2-256"])
  tunnel2_phase2_dh_group_numbers      = lookup(each.value, "tunnel2_phase2_dh_group_numbers", [19])
  tunnel2_phase2_encryption_algorithms = lookup(each.value, "tunnel2_phase2_encryption_algorithms", ["AES256-GCM-16"])
  tunnel2_phase2_integrity_algorithms  = lookup(each.value, "tunnel2_phase2_integrity_algorithms", ["SHA2-256"])
  tunnel2_startup_action               = lookup(each.value, "tunnel2_startup_action", "add")
  tunnel2_dpd_timeout_action           = lookup(each.value, "tunnel2_dpd_timeout_action", "restart")
  tags = merge(var.tags, { Name = "${var.tgw_name}-vpn-${each.key}" })
}

resource "aws_ec2_transit_gateway_route_table_association" "edge" {
  for_each                       = var.customer_gateways
  transit_gateway_attachment_id  = tolist(aws_vpn_connection.this[each.key].transit_gateway_attachment_id != null ? [aws_vpn_connection.this[each.key].transit_gateway_attachment_id] : [])[0]
  transit_gateway_route_table_id = aws_ec2_transit_gateway_route_table.edge.id
  depends_on                     = [aws_vpn_connection.this]
}

resource "aws_ec2_transit_gateway_route_table_propagation" "vpn_to_spoke" {
  for_each                       = var.customer_gateways
  transit_gateway_attachment_id  = tolist(aws_vpn_connection.this[each.key].transit_gateway_attachment_id != null ? [aws_vpn_connection.this[each.key].transit_gateway_attachment_id] : [])[0]
  transit_gateway_route_table_id = aws_ec2_transit_gateway_route_table.spoke.id
  depends_on                     = [aws_vpn_connection.this]
}

resource "aws_ec2_transit_gateway_route" "blackhole" {
  for_each                       = var.blackhole_routes
  destination_cidr_block         = each.value
  transit_gateway_route_table_id = aws_ec2_transit_gateway_route_table.spoke.id
  blackhole                      = true
}

resource "aws_route" "vpc_to_tgw" {
  for_each = {
    for entry in flatten([
      for vpc_key, vpc_val in var.vpc_attachments : [
        for rt_id in lookup(vpc_val, "route_table_ids", []) : {
          key            = "${vpc_key}-${rt_id}"
          route_table_id = rt_id
          destination    = lookup(vpc_val, "tgw_route_destination", "0.0.0.0/0")
        }
      ]
    ]) : entry.key => entry
  }
  route_table_id         = each.value.route_table_id
  destination_cidr_block = each.value.destination
  transit_gateway_id     = aws_ec2_transit_gateway.this.id
}
