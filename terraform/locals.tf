###############################################################################
# locals.tf
# Central definitions for all VPC CIDRs, subnet allocations, and shared tags.
#
# CIDR allocation summary
# ──────────────────────────────────────────────────────────────────────────
#  us-east-1
#    10.0.0.0/16   Security VPC (inspection / firewall)
#    10.1.0.0/16   SAP ERP Production
#    10.2.0.0/16   SAP BW/4HANA Production
#    10.3.0.0/16   SAP PI/PO Integration
#    10.4.0.0/16   SAP CRM Production
#    10.5.0.0/16   SAP SCM Production
#    10.6.0.0/16   SAP GRC Production
#    10.7.0.0/16   SAP HANA Platform Production
#    10.8.0.0/16   SAP Non-Production (QA / UAT)
#    10.9.0.0/16   SAP Development
#
#  us-west-2
#    10.100.0.0/16  Security VPC DR
#    10.101.0.0/16  SAP ERP DR
#    10.102.0.0/16  SAP BW/4HANA DR
#    10.103.0.0/16  SAP HANA Platform DR
#    10.104.0.0/16  SAP Shared Services DR
#
# Subnet layout per /16 VPC (Security VPC)
# ──────────────────────────────────────────────────────────────────────────
#  10.X.0.0/24   public-az1          (Internet-facing, NAT GW)
#  10.X.1.0/24   public-az2
#  10.X.2.0/24   gwlbe-az1           (GWLB Endpoint – post-inspection routing)
#  10.X.3.0/24   gwlbe-az2
#  10.X.4.0/24   appliance-az1       (GWLB + PA firewall data interfaces)
#  10.X.5.0/24   appliance-az2
#  10.X.6.0/24   mgmt-az1            (PA management interfaces, Panorama)
#  10.X.7.0/24   mgmt-az2
#  10.X.8.0/28   tgw-attach-az1      (TGW attachment ENIs)
#  10.X.8.16/28  tgw-attach-az2
#
# Subnet layout per /16 VPC (Workload SAP VPC)
# ──────────────────────────────────────────────────────────────────────────
#  10.X.0.0/24   sap-app-az1         (SAP Application servers: ABAP / NetWeaver)
#  10.X.1.0/24   sap-app-az2
#  10.X.2.0/24   sap-db-az1          (SAP HANA database servers)
#  10.X.3.0/24   sap-db-az2
#  10.X.4.0/24   sap-web-az1         (SAP Web Dispatcher / Fiori Launchpad)
#  10.X.5.0/24   sap-web-az2
#  10.X.6.0/24   mgmt-az1            (Management / jump hosts)
#  10.X.7.0/24   mgmt-az2
#  10.X.8.0/28   tgw-attach-az1
#  10.X.8.16/28  tgw-attach-az2
###############################################################################

locals {
  # ── Common resource tags ──────────────────────────────────────────────────
  common_tags = {
    Project     = var.project
    Environment = var.environment
    Owner       = var.owner
    ManagedBy   = "Terraform"
  }

  # ── Security VPC CIDRs ────────────────────────────────────────────────────
  east1_security_vpc_cidr = "10.0.0.0/16"
  west2_security_vpc_cidr = "10.100.0.0/16"

  # ── us-east-1 Workload VPCs (9 SAP VPCs) ─────────────────────────────────
  east1_workload_vpcs = {
    "sap-east1-vpc-01" = {
      cidr    = "10.1.0.0/16"
      purpose = "sap-erp-prod"
      system  = "SAP ERP / S4HANA Production"
    }
    "sap-east1-vpc-02" = {
      cidr    = "10.2.0.0/16"
      purpose = "sap-bw-prod"
      system  = "SAP BW/4HANA Production"
    }
    "sap-east1-vpc-03" = {
      cidr    = "10.3.0.0/16"
      purpose = "sap-pi-prod"
      system  = "SAP PI/PO Integration Production"
    }
    "sap-east1-vpc-04" = {
      cidr    = "10.4.0.0/16"
      purpose = "sap-crm-prod"
      system  = "SAP CRM Production"
    }
    "sap-east1-vpc-05" = {
      cidr    = "10.5.0.0/16"
      purpose = "sap-scm-prod"
      system  = "SAP SCM Production"
    }
    "sap-east1-vpc-06" = {
      cidr    = "10.6.0.0/16"
      purpose = "sap-grc-prod"
      system  = "SAP GRC Production"
    }
    "sap-east1-vpc-07" = {
      cidr    = "10.7.0.0/16"
      purpose = "sap-hana-prod"
      system  = "SAP HANA Platform Production"
    }
    "sap-east1-vpc-08" = {
      cidr    = "10.8.0.0/16"
      purpose = "sap-nonprod"
      system  = "SAP Non-Production QA/UAT"
    }
    "sap-east1-vpc-09" = {
      cidr    = "10.9.0.0/16"
      purpose = "sap-dev"
      system  = "SAP Development"
    }
  }

  # ── us-west-2 Workload VPCs (4 SAP VPCs – DR site) ───────────────────────
  west2_workload_vpcs = {
    "sap-west2-vpc-01" = {
      cidr    = "10.101.0.0/16"
      purpose = "sap-erp-dr"
      system  = "SAP ERP / S4HANA DR"
    }
    "sap-west2-vpc-02" = {
      cidr    = "10.102.0.0/16"
      purpose = "sap-bw-dr"
      system  = "SAP BW/4HANA DR"
    }
    "sap-west2-vpc-03" = {
      cidr    = "10.103.0.0/16"
      purpose = "sap-hana-dr"
      system  = "SAP HANA Platform DR"
    }
    "sap-west2-vpc-04" = {
      cidr    = "10.104.0.0/16"
      purpose = "sap-shared-dr"
      system  = "SAP Shared Services DR"
    }
  }

  # ── Aggregated CIDR lists (used in TGW route tables and SGs) ─────────────
  east1_spoke_cidrs = [for k, v in local.east1_workload_vpcs : v.cidr]
  west2_spoke_cidrs = [for k, v in local.west2_workload_vpcs : v.cidr]

  # All East-1 CIDRs (security + all spokes)
  all_east1_cidrs = concat([local.east1_security_vpc_cidr], local.east1_spoke_cidrs)
  # All West-2 CIDRs (security + all spokes)
  all_west2_cidrs = concat([local.west2_security_vpc_cidr], local.west2_spoke_cidrs)

  # Super-aggregate for cross-region routing (10.0.0.0/8 covers all)
  east1_aggregate_cidr = "10.0.0.0/13"   # 10.0 – 10.7 (security + vpc-01 to vpc-07)
  east1_dev_cidr       = "10.8.0.0/15"   # 10.8 – 10.9 (non-prod + dev)
  west2_aggregate_cidr = "10.100.0.0/14" # 10.100 – 10.103
  west2_extra_cidr     = "10.104.0.0/16" # 10.104
}
