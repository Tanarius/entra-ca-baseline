output "display_name" {
  description = "Display name of the policy."
  value       = azuread_conditional_access_policy.this.display_name
}

output "state" {
  description = "enabled, disabled or enabledForReportingButNotEnforced."
  value       = azuread_conditional_access_policy.this.state
}

output "excluded_groups" {
  description = "Groups excluded from the policy. Used by the tests to prove every policy excludes the breakglass group."
  value       = azuread_conditional_access_policy.this.conditions[0].users[0].excluded_groups
}
