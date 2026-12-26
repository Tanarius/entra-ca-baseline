output "display_name" {
  description = "Display name of the policy."
  value       = azuread_conditional_access_policy.this.display_name
}

output "state" {
  description = "enabled, disabled or enabledForReportingButNotEnforced."
  value       = azuread_conditional_access_policy.this.state
}
