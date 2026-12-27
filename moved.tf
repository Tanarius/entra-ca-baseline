# The policies used to be three separate resources. They now live inside the module, which
# changes their address in state. These blocks tell Terraform it's the same policy at a new
# address, so it moves them in state instead of destroying and recreating them.
# Without them, the plan would delete "Require MFA for all users" (which is ON) and create a new one.

moved {
  from = azuread_conditional_access_policy.require_mfa_all_users
  to   = module.ca_policy["require_mfa_all_users"].azuread_conditional_access_policy.this
}

moved {
  from = azuread_conditional_access_policy.block_legacy_auth
  to   = module.ca_policy["block_legacy_auth"].azuread_conditional_access_policy.this
}

moved {
  from = azuread_conditional_access_policy.require_mfa_admins
  to   = module.ca_policy["require_mfa_admins"].azuread_conditional_access_policy.this
}
