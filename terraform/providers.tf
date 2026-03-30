###############################################################################
# providers.tf
# Terraform & AWS provider configuration for SAP multi-region infrastructure
# Regions: us-east-1 (primary) and us-west-2 (DR / secondary)
###############################################################################

terraform {
  required_version = ">= 1.5.0"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 5.0"
    }
  }

  # Uncomment and configure a remote backend for production use
  # backend "s3" {
  #   bucket         = "your-terraform-state-bucket"
  #   key            = "sap-infra/terraform.tfstate"
  #   region         = "us-east-1"
  #   encrypt        = true
  #   dynamodb_table = "terraform-state-lock"
  # }
}

# ── Primary region: us-east-1 ────────────────────────────────────────────────
provider "aws" {
  alias  = "east1"
  region = "us-east-1"

  default_tags {
    tags = {
      Project     = "SAP-Infra"
      ManagedBy   = "Terraform"
      Environment = "prod"
    }
  }
}

# ── Secondary / DR region: us-west-2 ─────────────────────────────────────────
provider "aws" {
  alias  = "west2"
  region = "us-west-2"

  default_tags {
    tags = {
      Project     = "SAP-Infra"
      ManagedBy   = "Terraform"
      Environment = "prod"
    }
  }
}
