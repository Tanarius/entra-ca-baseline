# Offline tests for the whole baseline. A mock azuread provider stands in for Entra, so
# these run in CI with no credentials and never touch a tenant. Run with: terraform test

mock_provider "azuread" {
  # The mock makes up random strings for computed values, but azuread_group_member checks
  # that the group ID is a real GUID. Give the mock group a fixed, valid one.
  mock_resource "azuread_group" {
    defaults = {
      object_id = "aaaaaaaa-bbbb-cccc-dddd-eeeeeeeeeeee"
    }
  }
}

variables {
  breakglass_object_id = "11111111-2222-3333-4444-555555555555"
}

# The rule the whole lab depends on: breakglass can never be locked out.
run "every_policy_excludes_the_breakglass_group" {
  command = apply

  assert {
    condition     = length(module.ca_policy) > 0
    error_message = "No policies were created, so the exclusion check below would pass for the wrong reason."
  }

  assert {
    condition = alltrue([
      for key, policy in module.ca_policy :
      contains(policy.excluded_groups, azuread_group.ca_exclude_breakglass.object_id)
    ])
    error_message = "Every Conditional Access policy must exclude the breakglass group."
  }

  assert {
    condition     = azuread_group_member.breakglass.member_object_id == var.breakglass_object_id
    error_message = "The breakglass user must be the member of the exclusion group."
  }
}

# Only the policy that was already on in the tenant is enforced. Everything else starts
# in report-only, so a new policy can't block sign-ins by accident.
run "only_the_existing_mfa_policy_is_enforced" {
  command = apply

  assert {
    condition = toset([
      for key, policy in output.conditional_access_policies : key if policy.state == "enabled"
    ]) == toset(["require_mfa_all_users"])
    error_message = "Only require_mfa_all_users may be enforced. Any other policy must stay report-only until its sign-in logs are reviewed."
  }

  assert {
    condition = alltrue([
      for key, policy in output.conditional_access_policies :
      policy.state == "enabledForReportingButNotEnforced" if key != "require_mfa_all_users"
    ])
    error_message = "Every policy except require_mfa_all_users must be report-only (enabledForReportingButNotEnforced)."
  }
}

# A breakglass ID with capitals would make Terraform think the exclusion changed on
# every plan, so the variable rejects it.
run "rejects_a_breakglass_id_with_capitals" {
  command = plan

  variables {
    breakglass_object_id = "11111111-2222-3333-4444-55555555555A"
  }

  expect_failures = [var.breakglass_object_id]
}

run "rejects_a_breakglass_id_that_is_not_a_guid" {
  command = plan

  variables {
    breakglass_object_id = "breakglass@example.com"
  }

  expect_failures = [var.breakglass_object_id]
}
