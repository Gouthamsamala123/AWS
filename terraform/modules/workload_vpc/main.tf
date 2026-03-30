###############################################################################
# modules/workload_vpc/main.tf
#
# SAP Workload VPC – subnet layout (all relative to var.vpc_cidr /16)
# ─────────────────────────────────────────────────────────────────────
#  Offset  /prefix  Name              Purpose
#   0       /24     sap-app-az1       SAP App layer (ABAP AS, NetWeaver, S4)
#   1       /24     sap-app-az2
#   2       /24     sap-db-az1        SAP HANA database
#   3       /24     sap-db-az2
#   4       /24     sap-web-az1       SAP Web Dispatcher / Fiori Launchpad
#   5       /24     sap-web-az2
#   6       /24     mgmt-az1          Management, jump hosts, monitoring
#   7       /24     mgmt-az2
#  128      /28     tgw-attach-az1    TGW attachment ENIs (TGW requires /28 min)
#  129      /28     tgw-attach-az2
#
# Traffic model
# ─────────────────────────────────────────────────────────────────────
# All subnets send 0.0.0.0/0 → TGW.  The TGW spoke-rt redirects all
# traffic to the Security VPC for Palo Alto inspection (east-west and
# north-south).  Return traffic arrives via the TGW security-rt.
###############################################################################

locals {
  # Derive subnet CIDRs from the /16 VPC block using consistent offsets
  subnet_cidrs = {
    sap_app_az1    = cidrsubnet(var.vpc_cidr, 8, 0)   # /24
    sap_app_az2    = cidrsubnet(var.vpc_cidr, 8, 1)
    sap_db_az1     = cidrsubnet(var.vpc_cidr, 8, 2)
    sap_db_az2     = cidrsubnet(var.vpc_cidr, 8, 3)
    sap_web_az1    = cidrsubnet(var.vpc_cidr, 8, 4)
    sap_web_az2    = cidrsubnet(var.vpc_cidr, 8, 5)
    mgmt_az1       = cidrsubnet(var.vpc_cidr, 8, 6)
    mgmt_az2       = cidrsubnet(var.vpc_cidr, 8, 7)
    tgw_attach_az1 = cidrsubnet(var.vpc_cidr, 12, 128) # /28
    tgw_attach_az2 = cidrsubnet(var.vpc_cidr, 12, 129)
  }
}

# ── VPC ───────────────────────────────────────────────────────────────────────
resource "aws_vpc" "this" {
  cidr_block           = var.vpc_cidr
  enable_dns_hostnames = true # Required for SAP hostname-based licensing
  enable_dns_support   = true

  tags = merge(var.tags, {
    Name      = var.vpc_name
    SAPSystem = var.sap_system
  })
}

# ── SAP Application Subnets ───────────────────────────────────────────────────
resource "aws_subnet" "sap_app" {
  count             = 2
  vpc_id            = aws_vpc.this.id
  cidr_block        = count.index == 0 ? local.subnet_cidrs.sap_app_az1 : local.subnet_cidrs.sap_app_az2
  availability_zone = var.azs[count.index]

  tags = merge(var.tags, {
    Name   = "${var.vpc_name}-sap-app-${var.azs[count.index]}"
    Tier   = "sap-application"
    Layer  = "app"
  })
}

# ── SAP HANA Database Subnets ─────────────────────────────────────────────────
resource "aws_subnet" "sap_db" {
  count             = 2
  vpc_id            = aws_vpc.this.id
  cidr_block        = count.index == 0 ? local.subnet_cidrs.sap_db_az1 : local.subnet_cidrs.sap_db_az2
  availability_zone = var.azs[count.index]

  tags = merge(var.tags, {
    Name  = "${var.vpc_name}-sap-db-${var.azs[count.index]}"
    Tier  = "sap-database"
    Layer = "db"
  })
}

# ── SAP Web Dispatcher Subnets ────────────────────────────────────────────────
resource "aws_subnet" "sap_web" {
  count             = 2
  vpc_id            = aws_vpc.this.id
  cidr_block        = count.index == 0 ? local.subnet_cidrs.sap_web_az1 : local.subnet_cidrs.sap_web_az2
  availability_zone = var.azs[count.index]

  tags = merge(var.tags, {
    Name  = "${var.vpc_name}-sap-web-${var.azs[count.index]}"
    Tier  = "sap-web"
    Layer = "web"
  })
}

# ── Management Subnets ────────────────────────────────────────────────────────
resource "aws_subnet" "mgmt" {
  count             = 2
  vpc_id            = aws_vpc.this.id
  cidr_block        = count.index == 0 ? local.subnet_cidrs.mgmt_az1 : local.subnet_cidrs.mgmt_az2
  availability_zone = var.azs[count.index]

  tags = merge(var.tags, {
    Name  = "${var.vpc_name}-mgmt-${var.azs[count.index]}"
    Tier  = "management"
    Layer = "mgmt"
  })
}

# ── TGW Attachment Subnets (/28 – TGW only needs a few IPs) ──────────────────
resource "aws_subnet" "tgw_attach" {
  count             = 2
  vpc_id            = aws_vpc.this.id
  cidr_block        = count.index == 0 ? local.subnet_cidrs.tgw_attach_az1 : local.subnet_cidrs.tgw_attach_az2
  availability_zone = var.azs[count.index]

  tags = merge(var.tags, {
    Name  = "${var.vpc_name}-tgw-attach-${var.azs[count.index]}"
    Tier  = "transit-gateway"
    Layer = "tgw"
  })
}

# ── Transit Gateway VPC Attachment ────────────────────────────────────────────
resource "aws_ec2_transit_gateway_vpc_attachment" "this" {
  transit_gateway_id                              = var.tgw_id
  vpc_id                                          = aws_vpc.this.id
  subnet_ids                                      = aws_subnet.tgw_attach[*].id
  transit_gateway_default_route_table_association = false
  transit_gateway_default_route_table_propagation = false
  dns_support                                     = "enable"
  appliance_mode_support                          = "disable"

  tags = merge(var.tags, {
    Name      = "${var.vpc_name}-tgw-attachment"
    SAPSystem = var.sap_system
  })
}

###############################################################################
# Route Tables
# Each subnet tier has its own route table for traffic-policy flexibility.
# All tiers send 0.0.0.0/0 → TGW (inspection by Palo Alto in Security VPC).
###############################################################################

# ── SAP Application Route Table ───────────────────────────────────────────────
resource "aws_route_table" "sap_app_rt" {
  vpc_id = aws_vpc.this.id

  tags = merge(var.tags, {
    Name = "${var.vpc_name}-sap-app-rt"
    Tier = "sap-application"
  })
}

resource "aws_route_table_association" "sap_app_rta" {
  count          = 2
  subnet_id      = aws_subnet.sap_app[count.index].id
  route_table_id = aws_route_table.sap_app_rt.id
}

# Default route: send all traffic to TGW for centralized inspection
resource "aws_route" "sap_app_default" {
  route_table_id         = aws_route_table.sap_app_rt.id
  destination_cidr_block = "0.0.0.0/0"
  transit_gateway_id     = var.tgw_id

  depends_on = [aws_ec2_transit_gateway_vpc_attachment.this]
}

# ── SAP HANA Database Route Table ─────────────────────────────────────────────
resource "aws_route_table" "sap_db_rt" {
  vpc_id = aws_vpc.this.id

  tags = merge(var.tags, {
    Name = "${var.vpc_name}-sap-db-rt"
    Tier = "sap-database"
  })
}

resource "aws_route_table_association" "sap_db_rta" {
  count          = 2
  subnet_id      = aws_subnet.sap_db[count.index].id
  route_table_id = aws_route_table.sap_db_rt.id
}

resource "aws_route" "sap_db_default" {
  route_table_id         = aws_route_table.sap_db_rt.id
  destination_cidr_block = "0.0.0.0/0"
  transit_gateway_id     = var.tgw_id

  depends_on = [aws_ec2_transit_gateway_vpc_attachment.this]
}

# ── SAP Web Dispatcher Route Table ────────────────────────────────────────────
resource "aws_route_table" "sap_web_rt" {
  vpc_id = aws_vpc.this.id

  tags = merge(var.tags, {
    Name = "${var.vpc_name}-sap-web-rt"
    Tier = "sap-web"
  })
}

resource "aws_route_table_association" "sap_web_rta" {
  count          = 2
  subnet_id      = aws_subnet.sap_web[count.index].id
  route_table_id = aws_route_table.sap_web_rt.id
}

resource "aws_route" "sap_web_default" {
  route_table_id         = aws_route_table.sap_web_rt.id
  destination_cidr_block = "0.0.0.0/0"
  transit_gateway_id     = var.tgw_id

  depends_on = [aws_ec2_transit_gateway_vpc_attachment.this]
}

# ── Management Route Table ────────────────────────────────────────────────────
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
  transit_gateway_id     = var.tgw_id

  depends_on = [aws_ec2_transit_gateway_vpc_attachment.this]
}

# ── TGW Attachment Route Table ────────────────────────────────────────────────
# No explicit routes needed here – TGW manages return traffic to spoke VPCs.
resource "aws_route_table" "tgw_attach_rt" {
  vpc_id = aws_vpc.this.id

  tags = merge(var.tags, {
    Name = "${var.vpc_name}-tgw-attach-rt"
    Tier = "transit-gateway"
  })
}

resource "aws_route_table_association" "tgw_attach_rta" {
  count          = 2
  subnet_id      = aws_subnet.tgw_attach[count.index].id
  route_table_id = aws_route_table.tgw_attach_rt.id
}
