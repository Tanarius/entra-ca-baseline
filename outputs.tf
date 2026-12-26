# One-glance summary of the baseline: each policy's display name and whether it is
# enforced ("enabled") or report-only ("enabledForReportingButNotEnforced").
output "conditional_access_policies" {
  description = "Display name and state of each Conditional Access policy managed by this configuration."
  value = {
    for key, policy in module.ca_policy : key => {
      display_name = policy.display_name
      state        = policy.state
    }
  }
}
