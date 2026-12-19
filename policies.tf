# Conditional Access policies. The first two were built in the portal and imported (see imports.tf).
# The breakglass account is excluded from every policy so the tenant can never be fully locked out.

# Every user, every resource, must complete MFA. Already enforced in the tenant: stays ON.
resource "azuread_conditional_access_policy" "require_mfa_all_users" {
  display_name = "Require MFA for all users"
  state        = "enabled"

  conditions {
    client_app_types = ["all"]

    applications {
      included_applications = ["All"]
    }

    users {
      included_users = ["All"]
      # Belt and braces while switching: excluded directly AND via the group.
      excluded_users  = [var.breakglass_object_id]
      excluded_groups = [azuread_group.ca_exclude_breakglass.object_id]
    }
  }

  grant_controls {
    operator          = "OR"
    built_in_controls = ["mfa"]
  }
}

# Block legacy protocols (Exchange ActiveSync and "other clients") that cannot do MFA.
# Report-only: impact shows in sign-in logs, nothing is blocked yet.
resource "azuread_conditional_access_policy" "block_legacy_auth" {
  display_name = "Block legacy authentication"
  state        = "enabledForReportingButNotEnforced"

  conditions {
    client_app_types = ["exchangeActiveSync", "other"]

    applications {
      included_applications = ["All"]
    }

    users {
      included_users = ["All"]
      # Belt and braces while switching: excluded directly AND via the group.
      excluded_users  = [var.breakglass_object_id]
      excluded_groups = [azuread_group.ca_exclude_breakglass.object_id]
    }
  }

  grant_controls {
    operator          = "OR"
    built_in_controls = ["block"]
  }
}

# Anyone holding a privileged admin role must complete MFA. New policy, so it starts report-only:
# sign-in logs show who it would apply to, and nobody is blocked or prompted because of it yet.
resource "azuread_conditional_access_policy" "require_mfa_admins" {
  display_name = "Require MFA for admin roles"
  state        = "enabledForReportingButNotEnforced"

  conditions {
    client_app_types = ["all"]

    applications {
      included_applications = ["All"]
    }

    users {
      included_roles  = values(local.admin_role_template_ids)
      excluded_groups = [azuread_group.ca_exclude_breakglass.object_id]
    }
  }

  grant_controls {
    operator          = "OR"
    built_in_controls = ["mfa"]
  }
}
