###############################################################################
# modules/security_vpc/main.tf
#
# Security VPC – centralized inspection hub
#
# Architecture overview
# ─────────────────────────────────────────────────────────────────────────────
#
#  Internet
#     │  IGW edge association (ingress inspection route table)
#     ▼
#  public-az1/az2     – Internet GW, NAT Gateways (egress SNAT)
#     │
#     │  (return path from internet – via NAT GW)
#     ▼
#  gwlbe-az1/az2      – Gateway Load Balancer Endpoints
#     │  GENEVE encapsulation (UDP 6081)
#     ▼
#  appliance-az1/az2  – GWLB + Palo Alto VM-Series (active-active targets)
#     │
#     │  (inspected traffic returned by GWLB to endpoint)
#     ▼
#  gwlbe-az1/az2      – Post-inspection routing:
#                         East-West → TGW → destination spoke
#                         North-South → NAT GW → Internet
#     ▲
#  tgw-attach-az1/az2 – TGW attachment
#     │  Default route → GWLBE (forces inspection of all inbound spoke traffic)
#     │
#  Transit Gateway (spoke-rt: all → Security VPC)
#
# Subnet CIDR offsets (from /16 vpc_cidr)
# ─────────────────────────────────────────────────────────────────────────────
#  Offset  /prefix  Subnet name
#   0       /24     public-az1
#   1       /24     public-az2
#   2       /24     gwlbe-az1
#   3       /24     gwlbe-az2
#   4       /24     appliance-az1
#   5       /24     appliance-az2
#   6       /24     mgmt-az1
#   7       /24     mgmt-az2
#  128      /28     tgw-attach-az1
#  129      /28     tgw-attach-az2
###############################################################################

locals {
  subnet_cidrs = {
    public_az1      = cidrsubnet(var.vpc_cidr, 8, 0)
    public_az2      = cidrsubnet(var.vpc_cidr, 8, 1)
    gwlbe_az1       = cidrsubnet(var.vpc_cidr, 8, 2)
    gwlbe_az2       = cidrsubnet(var.vpc_cidr, 8, 3)
    appliance_az1   = cidrsubnet(var.vpc_cidr, 8, 4)
    appliance_az2   = cidrsubnet(var.vpc_cidr, 8, 5)
    mgmt_az1        = cidrsubnet(var.vpc_cidr, 8, 6)
    mgmt_az2        = cidrsubnet(var.vpc_cidr, 8, 7)
    tgw_attach_az1  = cidrsubnet(var.vpc_cidr, 12, 128)
    tgw_attach_az2  = cidrsubnet(var.vpc_cidr, 12, 129)
  }

  # Combine spoke CIDRs for generating return routes in gwlbe-rt
  all_return_cidrs = concat(var.spoke_cidrs, var.cross_region_cidrs)
}

# ── VPC ───────────────────────────────────────────────────────────────────────
resource "aws_vpc" "this" {
  cidr_block           = var.vpc_cidr
  enable_dns_hostnames = true
  enable_dns_support   = true

  tags = merge(var.tags, {
    Name = var.vpc_name
    Role = "security-inspection"
  })
}

# ── Internet Gateway ──────────────────────────────────────────────────────────
resource "aws_internet_gateway" "this" {
  vpc_id = aws_vpc.this.id

  tags = merge(var.tags, {
    Name = "${var.vpc_name}-igw"
  })
}

# ── Subnets: Public ───────────────────────────────────────────────────────────
resource "aws_subnet" "public" {
  count             = 2
  vpc_id            = aws_vpc.this.id
  cidr_block        = count.index == 0 ? local.subnet_cidrs.public_az1 : local.subnet_cidrs.public_az2
  availability_zone = var.azs[count.index]

  tags = merge(var.tags, {
    Name = "${var.vpc_name}-public-${var.azs[count.index]}"
    Tier = "public"
  })
}

# ── Subnets: GWLB Endpoints ───────────────────────────────────────────────────
resource "aws_subnet" "gwlbe" {
  count             = 2
  vpc_id            = aws_vpc.this.id
  cidr_block        = count.index == 0 ? local.subnet_cidrs.gwlbe_az1 : local.subnet_cidrs.gwlbe_az2
  availability_zone = var.azs[count.index]

  tags = merge(var.tags, {
    Name = "${var.vpc_name}-gwlbe-${var.azs[count.index]}"
    Tier = "gwlb-endpoint"
  })
}

# ── Subnets: Appliance (GWLB + PA data interfaces) ────────────────────────────
resource "aws_subnet" "appliance" {
  count             = 2
  vpc_id            = aws_vpc.this.id
  cidr_block        = count.index == 0 ? local.subnet_cidrs.appliance_az1 : local.subnet_cidrs.appliance_az2
  availability_zone = var.azs[count.index]

  tags = merge(var.tags, {
    Name = "${var.vpc_name}-appliance-${var.azs[count.index]}"
    Tier = "appliance"
  })
}

# ── Subnets: Management ───────────────────────────────────────────────────────
resource "aws_subnet" "mgmt" {
  count             = 2
  vpc_id            = aws_vpc.this.id
  cidr_block        = count.index == 0 ? local.subnet_cidrs.mgmt_az1 : local.subnet_cidrs.mgmt_az2
  availability_zone = var.azs[count.index]

  tags = merge(var.tags, {
    Name = "${var.vpc_name}-mgmt-${var.azs[count.index]}"
    Tier = "management"
  })
}

# ── Subnets: TGW Attachment ───────────────────────────────────────────────────
resource "aws_subnet" "tgw_attach" {
  count             = 2
  vpc_id            = aws_vpc.this.id
  cidr_block        = count.index == 0 ? local.subnet_cidrs.tgw_attach_az1 : local.subnet_cidrs.tgw_attach_az2
  availability_zone = var.azs[count.index]

  tags = merge(var.tags, {
    Name = "${var.vpc_name}-tgw-attach-${var.azs[count.index]}"
    Tier = "transit-gateway"
  })
}

# ── Elastic IPs for NAT Gateways ──────────────────────────────────────────────
resource "aws_eip" "nat" {
  count  = 2
  domain = "vpc"

  tags = merge(var.tags, {
    Name = "${var.vpc_name}-nat-eip-${var.azs[count.index]}"
  })

  depends_on = [aws_internet_gateway.this]
}

# ── NAT Gateways (one per AZ for high availability) ──────────────────────────
resource "aws_nat_gateway" "this" {
  count         = 2
  allocation_id = aws_eip.nat[count.index].id
  subnet_id     = aws_subnet.public[count.index].id

  tags = merge(var.tags, {
    Name = "${var.vpc_name}-nat-gw-${var.azs[count.index]}"
  })

  depends_on = [aws_internet_gateway.this]
}

###############################################################################
# Security Groups
###############################################################################

# ── PA Data Interface SG ──────────────────────────────────────────────────────
# Allows all traffic needed for GENEVE-encapsulated inspection (UDP 6081 from
# the GWLB in the same subnet) plus health check traffic.
resource "aws_security_group" "pa_data_sg" {
  name        = "${var.vpc_name}-pa-data-sg"
  description = "Palo Alto data interface – GWLB GENEVE traffic and health checks"
  vpc_id      = aws_vpc.this.id

  ingress {
    description = "GWLB GENEVE encapsulated traffic"
    from_port   = 6081
    to_port     = 6081
    protocol    = "udp"
    cidr_blocks = [local.subnet_cidrs.appliance_az1, local.subnet_cidrs.appliance_az2]
  }

  ingress {
    description = "GWLB health check (TCP 80)"
    from_port   = 80
    to_port     = 80
    protocol    = "tcp"
    cidr_blocks = [local.subnet_cidrs.appliance_az1, local.subnet_cidrs.appliance_az2]
  }

  ingress {
    description = "Allow all intra-VPC (GWLB uses overlay; PA inspects encapsulated frames)"
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = [var.vpc_cidr]
  }

  egress {
    description = "Allow all outbound"
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = merge(var.tags, {
    Name = "${var.vpc_name}-pa-data-sg"
  })
}

# ── PA Management Interface SG ────────────────────────────────────────────────
resource "aws_security_group" "pa_mgmt_sg" {
  name        = "${var.vpc_name}-pa-mgmt-sg"
  description = "Palo Alto management interface – HTTPS and SSH from admin CIDRs"
  vpc_id      = aws_vpc.this.id

  ingress {
    description = "HTTPS management (Panorama, web UI)"
    from_port   = 443
    to_port     = 443
    protocol    = "tcp"
    cidr_blocks = var.pa_mgmt_allowed_cidrs
  }

  ingress {
    description = "SSH management"
    from_port   = 22
    to_port     = 22
    protocol    = "tcp"
    cidr_blocks = var.pa_mgmt_allowed_cidrs
  }

  ingress {
    description = "Panorama HA / log forwarding (TCP 3978)"
    from_port   = 3978
    to_port     = 3978
    protocol    = "tcp"
    cidr_blocks = var.pa_mgmt_allowed_cidrs
  }

  egress {
    description = "Allow all outbound (license activation, content updates)"
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = merge(var.tags, {
    Name = "${var.vpc_name}-pa-mgmt-sg"
  })
}

###############################################################################
# Palo Alto VM-Series Firewall Instances (active-active via GWLB)
# Two firewalls, one per AZ.  GWLB distributes flows using 5-tuple hashing.
# Each PA instance handles its flows independently (no traditional HA pair
# needed – GWLB provides health-based failover).
###############################################################################

# ── PA Management Network Interfaces ─────────────────────────────────────────
resource "aws_network_interface" "pa_mgmt" {
  count           = 2
  subnet_id       = aws_subnet.mgmt[count.index].id
  security_groups = [aws_security_group.pa_mgmt_sg.id]
  description     = "PA Firewall ${count.index + 1} management interface"

  tags = merge(var.tags, {
    Name = "${var.vpc_name}-pa${count.index + 1}-mgmt-eni"
  })
}

# ── PA Data Network Interfaces ────────────────────────────────────────────────
# source_dest_check = false is REQUIRED so that PA can inspect and forward
# packets that are not addressed to the interface's own IP.
resource "aws_network_interface" "pa_data" {
  count             = 2
  subnet_id         = aws_subnet.appliance[count.index].id
  security_groups   = [aws_security_group.pa_data_sg.id]
  source_dest_check = false
  description       = "PA Firewall ${count.index + 1} data interface (GWLB target)"

  tags = merge(var.tags, {
    Name = "${var.vpc_name}-pa${count.index + 1}-data-eni"
  })
}

# ── PA EC2 Instances ──────────────────────────────────────────────────────────
resource "aws_instance" "palo_alto" {
  count         = 2
  ami           = var.pa_ami_id
  instance_type = var.pa_instance_type
  key_name      = var.pa_key_name

  # eth0 = management (device_index 0)
  network_interface {
    device_index         = 0
    network_interface_id = aws_network_interface.pa_mgmt[count.index].id
  }

  # eth1 = data plane (device_index 1) – registered as GWLB target
  network_interface {
    device_index         = 1
    network_interface_id = aws_network_interface.pa_data[count.index].id
  }

  # Disable source/dest check at instance level as well
  # (already set on the ENI but belt-and-suspenders for safety)
  ebs_optimized = true

  root_block_device {
    volume_type           = "gp3"
    volume_size           = 60
    delete_on_termination = true
    encrypted             = true
  }

  tags = merge(var.tags, {
    Name = "${var.vpc_name}-palo-alto-fw${count.index + 1}-${var.azs[count.index]}"
    Role = "firewall"
    AZ   = var.azs[count.index]
  })

  lifecycle {
    # Prevent accidental replacement of running firewalls
    ignore_changes = [ami]
  }
}

###############################################################################
# Gateway Load Balancer (GWLB) + Target Group
###############################################################################

# ── GWLB ─────────────────────────────────────────────────────────────────────
resource "aws_lb" "gwlb" {
  name               = "${var.vpc_name}-gwlb"
  load_balancer_type = "gateway"
  # GWLB requires one subnet per AZ in the appliance subnets
  subnets = aws_subnet.appliance[*].id

  enable_deletion_protection       = true
  enable_cross_zone_load_balancing = true

  tags = merge(var.tags, {
    Name = "${var.vpc_name}-gwlb"
  })
}

# ── GWLB Target Group ─────────────────────────────────────────────────────────
# target_type = "ip" allows targeting the PA data interface IP directly.
resource "aws_lb_target_group" "pa_tg" {
  name             = "${var.vpc_name}-pa-tg"
  target_type      = "ip"
  protocol         = "GENEVE"
  port             = 6081
  vpc_id           = aws_vpc.this.id

  health_check {
    enabled             = true
    protocol            = "TCP"
    port                = "80"
    healthy_threshold   = 3
    unhealthy_threshold = 3
    interval            = 10
    timeout             = 5
  }

  tags = merge(var.tags, {
    Name = "${var.vpc_name}-pa-tg"
  })
}

# ── GWLB Listener ─────────────────────────────────────────────────────────────
resource "aws_lb_listener" "gwlb_listener" {
  load_balancer_arn = aws_lb.gwlb.arn
  protocol          = "GENEVE"
  port              = 6081

  default_action {
    type             = "forward"
    target_group_arn = aws_lb_target_group.pa_tg.arn
  }
}

# ── GWLB Target Group Attachments ────────────────────────────────────────────
# Register each PA firewall's data interface IP as a target.
resource "aws_lb_target_group_attachment" "pa" {
  count            = 2
  target_group_arn = aws_lb_target_group.pa_tg.arn
  target_id        = aws_network_interface.pa_data[count.index].private_ip
  port             = 6081

  depends_on = [aws_instance.palo_alto]
}

###############################################################################
# GWLB Endpoint Service & Endpoints
# The endpoint service exposes the GWLB; endpoints in the gwlbe subnets act
# as bump-in-the-wire inspection points for all traffic from the TGW.
###############################################################################

# ── VPC Endpoint Service (exposes the GWLB) ───────────────────────────────────
resource "aws_vpc_endpoint_service" "gwlb_eps" {
  acceptance_required        = false
  gateway_load_balancer_arns = [aws_lb.gwlb.arn]

  tags = merge(var.tags, {
    Name = "${var.vpc_name}-gwlb-endpoint-service"
  })
}

# ── GWLB Endpoints (one per AZ in the gwlbe subnets) ─────────────────────────
# Traffic routed to these endpoints is GENEVE-encapsulated and forwarded to the
# GWLB which distributes it across the PA firewall targets.
resource "aws_vpc_endpoint" "gwlbe" {
  count             = 2
  vpc_id            = aws_vpc.this.id
  service_name      = aws_vpc_endpoint_service.gwlb_eps.service_name
  vpc_endpoint_type = "GatewayLoadBalancer"
  subnet_ids        = [aws_subnet.gwlbe[count.index].id]

  tags = merge(var.tags, {
    Name = "${var.vpc_name}-gwlbe-${var.azs[count.index]}"
    AZ   = var.azs[count.index]
  })
}

# ── TGW VPC Attachment ────────────────────────────────────────────────────────
# appliance_mode_support = "enable" is CRITICAL: it ensures return traffic for
# a given flow always goes to the same AZ (required for stateful inspection).
resource "aws_ec2_transit_gateway_vpc_attachment" "this" {
  transit_gateway_id                              = var.tgw_id
  vpc_id                                          = aws_vpc.this.id
  subnet_ids                                      = aws_subnet.tgw_attach[*].id
  transit_gateway_default_route_table_association = false
  transit_gateway_default_route_table_propagation = false
  dns_support                                     = "enable"
  appliance_mode_support                          = "enable" # Required for stateful inspection

  tags = merge(var.tags, {
    Name = "${var.vpc_name}-tgw-attachment"
    Role = "security-inspection"
  })
}

###############################################################################
# Route Tables
###############################################################################

# ── Public Route Table ────────────────────────────────────────────────────────
# Public subnets host NAT Gateways.  Default route to IGW.
resource "aws_route_table" "public_rt" {
  vpc_id = aws_vpc.this.id

  tags = merge(var.tags, {
    Name = "${var.vpc_name}-public-rt"
    Tier = "public"
  })
}

resource "aws_route_table_association" "public_rta" {
  count          = 2
  subnet_id      = aws_subnet.public[count.index].id
  route_table_id = aws_route_table.public_rt.id
}

resource "aws_route" "public_default" {
  route_table_id         = aws_route_table.public_rt.id
  destination_cidr_block = "0.0.0.0/0"
  gateway_id             = aws_internet_gateway.this.id
}

# ── GWLBE Route Tables (one per AZ for AZ-local NAT GW) ──────────────────────
# After GWLB inspection, this route table determines the next hop:
#   - Spoke VPC CIDRs → TGW (east-west post-inspection forwarding)
#   - Cross-region CIDRs → TGW (inter-region post-inspection forwarding)
#   - 0.0.0.0/0 → NAT GW (north-south internet egress)
resource "aws_route_table" "gwlbe_rt" {
  count  = 2
  vpc_id = aws_vpc.this.id

  tags = merge(var.tags, {
    Name = "${var.vpc_name}-gwlbe-rt-${var.azs[count.index]}"
    Tier = "gwlb-endpoint"
  })
}

resource "aws_route_table_association" "gwlbe_rta" {
  count          = 2
  subnet_id      = aws_subnet.gwlbe[count.index].id
  route_table_id = aws_route_table.gwlbe_rt[count.index].id
}

# Internet egress after inspection → AZ-local NAT GW
resource "aws_route" "gwlbe_default" {
  count                  = 2
  route_table_id         = aws_route_table.gwlbe_rt[count.index].id
  destination_cidr_block = "0.0.0.0/0"
  nat_gateway_id         = aws_nat_gateway.this[count.index].id
}

# Return routes for spoke VPC CIDRs and cross-region CIDRs → TGW
# (post-inspection east-west forwarding back through TGW)
resource "aws_route" "gwlbe_spoke_return" {
  count                  = length(local.all_return_cidrs) * 2
  route_table_id         = aws_route_table.gwlbe_rt[count.index % 2].id
  destination_cidr_block = local.all_return_cidrs[floor(count.index / 2)]
  transit_gateway_id     = var.tgw_id

  depends_on = [aws_ec2_transit_gateway_vpc_attachment.this]
}

# ── Appliance Route Table ─────────────────────────────────────────────────────
# PA firewall data-plane subnets.  Default route to IGW allows GWLB health
# probes and any direct PA data-plane internet access (if configured).
resource "aws_route_table" "appliance_rt" {
  vpc_id = aws_vpc.this.id

  tags = merge(var.tags, {
    Name = "${var.vpc_name}-appliance-rt"
    Tier = "appliance"
  })
}

resource "aws_route_table_association" "appliance_rta" {
  count          = 2
  subnet_id      = aws_subnet.appliance[count.index].id
  route_table_id = aws_route_table.appliance_rt.id
}

resource "aws_route" "appliance_default" {
  route_table_id         = aws_route_table.appliance_rt.id
  destination_cidr_block = "0.0.0.0/0"
  gateway_id             = aws_internet_gateway.this.id
}

# ── Management Route Table ────────────────────────────────────────────────────
# PA management interfaces need internet access for licensing, content updates,
# and Panorama connectivity.
resource "aws_route_table" "mgmt_rt" {
  vpc_id = aws_vpc.this.id

  tags = merge(var.tags, {
    Name = "${var.vpc_name}-mgmt-rt"
    Tier = "management"
  })
}

resource "aws_route_table_association" "mgmt_rta" {
  count          = 2
  subnet_id      = aws_subnet.mgmt[count.index].id
  route_table_id = aws_route_table.mgmt_rt.id
}

resource "aws_route" "mgmt_default" {
  route_table_id         = aws_route_table.mgmt_rt.id
  destination_cidr_block = "0.0.0.0/0"
  gateway_id             = aws_internet_gateway.this.id
}

# ── TGW Attachment Route Tables (one per AZ → AZ-local GWLBE) ─────────────────
# ALL traffic arriving from the TGW is redirected to the GWLB Endpoint for
# inspection by the Palo Alto firewalls before being forwarded.
resource "aws_route_table" "tgw_attach_rt" {
  count  = 2
  vpc_id = aws_vpc.this.id

  tags = merge(var.tags, {
    Name = "${var.vpc_name}-tgw-attach-rt-${var.azs[count.index]}"
    Tier = "transit-gateway"
  })
}

resource "aws_route_table_association" "tgw_attach_rta" {
  count          = 2
  subnet_id      = aws_subnet.tgw_attach[count.index].id
  route_table_id = aws_route_table.tgw_attach_rt[count.index].id
}

# Force all inbound TGW traffic through the AZ-local GWLB Endpoint
resource "aws_route" "tgw_attach_to_gwlbe" {
  count                  = 2
  route_table_id         = aws_route_table.tgw_attach_rt[count.index].id
  destination_cidr_block = "0.0.0.0/0"
  vpc_endpoint_id        = aws_vpc_endpoint.gwlbe[count.index].id
}

# ── IGW Ingress Route Table (Edge Association) ─────────────────────────────────
# Associates with the Internet Gateway to intercept inbound internet traffic
# destined for spoke VPCs and route it through the GWLB Endpoint for inspection
# before forwarding to the NAT Gateway / final destination.
resource "aws_route_table" "igw_ingress_rt" {
  vpc_id = aws_vpc.this.id

  tags = merge(var.tags, {
    Name = "${var.vpc_name}-igw-ingress-rt"
    Tier = "internet-edge"
  })
}

resource "aws_route_table_association" "igw_edge_assoc" {
  gateway_id     = aws_internet_gateway.this.id
  route_table_id = aws_route_table.igw_ingress_rt.id
}

# Route inbound internet traffic destined for any internal CIDR through GWLBe-az1
# (az1 used as default for internet ingress; GWLB balances to active PAs)
resource "aws_route" "igw_ingress_to_gwlbe" {
  count                  = length(local.all_return_cidrs)
  route_table_id         = aws_route_table.igw_ingress_rt.id
  destination_cidr_block = local.all_return_cidrs[count.index]
  vpc_endpoint_id        = aws_vpc_endpoint.gwlbe[0].id
}
