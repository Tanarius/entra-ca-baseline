terraform {
  required_version = ">= 1.6.0"

  # State lives in HCP Terraform (free tier). The workspace runs in Local
  # execution mode: HCP Terraform only stores and locks the state, and
  # Terraform itself runs on my PC or on the GitHub Actions runner.
  cloud {
    organization = "tanarius-labs"

    workspaces {
      name = "entra-ca-baseline"
    }
  }

  required_providers {
    azuread = {
      source  = "hashicorp/azuread"
      version = "~> 3.0"
    }
  }
}

# Left empty on purpose: the provider reads its settings from the environment.
# Locally that is ARM_CLIENT_ID, ARM_TENANT_ID and ARM_CLIENT_SECRET.
# In GitHub Actions it is ARM_USE_OIDC with no secret at all (see .github/workflows/terraform.yml).
provider "azuread" {}
