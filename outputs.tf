# One-glance summary of the baseline: each policy's display name and whether it is
# enforced ("enabled") or report-only ("enabledForReportingButNotEnforced").
output "conditional_access_policies" {
  description = "Display name and state of each Conditional Access policy managed by this configuration."
  value = {
    require_mfa_all_users = {
      display_name = azuread_conditional_access_policy.require_mfa_all_users.display_name
      state        = azuread_conditional_access_policy.require_mfa_all_users.state
    }
    block_legacy_auth = {
      display_name = azuread_conditional_access_policy.block_legacy_auth.display_name
      state        = azuread_conditional_access_policy.block_legacy_auth.state
    }
    require_mfa_admins = {
      display_name = azuread_conditional_access_policy.require_mfa_admins.display_name
      state        = azuread_conditional_access_policy.require_mfa_admins.state
    }
  }
}
