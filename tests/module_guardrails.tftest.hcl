# Offline tests for the ca-policy module on its own. They check the guardrails that make
# the module safe to reuse: report-only by default, and no policy without an exclusion.

mock_provider "azuread" {}

run "defaults_to_report_only" {
  command = plan

  module {
    source = "./modules/ca-policy"
  }

  variables {
    display_name      = "Test policy"
    included_users    = ["All"]
    excluded_groups   = ["00000000-0000-0000-0000-000000000001"]
    built_in_controls = ["mfa"]
  }

  assert {
    condition     = azuread_conditional_access_policy.this.state == "enabledForReportingButNotEnforced"
    error_message = "A policy created without a state must be report-only."
  }

  assert {
    condition     = toset(azuread_conditional_access_policy.this.conditions[0].users[0].excluded_groups) == toset(["00000000-0000-0000-0000-000000000001"])
    error_message = "The module must pass the exclusion groups through to the policy unchanged."
  }
}

run "refuses_a_policy_with_no_exclusions" {
  command = plan

  module {
    source = "./modules/ca-policy"
  }

  variables {
    display_name      = "No exclusions"
    included_users    = ["All"]
    excluded_groups   = []
    built_in_controls = ["mfa"]
  }

  expect_failures = [var.excluded_groups]
}

run "rejects_an_unknown_state" {
  command = plan

  module {
    source = "./modules/ca-policy"
  }

  variables {
    display_name      = "Bad state"
    state             = "on"
    included_users    = ["All"]
    excluded_groups   = ["00000000-0000-0000-0000-000000000001"]
    built_in_controls = ["mfa"]
  }

  expect_failures = [var.state]
}
