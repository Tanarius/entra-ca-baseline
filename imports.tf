# Adopt the two policies that were built by hand in the Entra admin center.
# Importing records them in Terraform state; it does not create or change anything in the tenant.
# azuread v3 expects the full Graph path as the import ID, not the bare GUID.

import {
  to = azuread_conditional_access_policy.require_mfa_all_users
  id = "/identity/conditionalAccess/policies/${var.require_mfa_policy_id}"
}

import {
  to = azuread_conditional_access_policy.block_legacy_auth
  id = "/identity/conditionalAccess/policies/${var.block_legacy_auth_policy_id}"
}
