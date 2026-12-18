terraform {
  required_providers {
    azuread = {
      source  = "hashicorp/azuread"
      version = "~> 3.0"
    }
  }
}

# Left empty on purpose: the provider reads ARM_CLIENT_ID, ARM_TENANT_ID and
# ARM_CLIENT_SECRET from the environment, so no credentials live in code.
provider "azuread" {}
