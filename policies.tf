# Conditional Access policies, as data. Each entry becomes one policy through the ca-policy module.
# Adding a policy means adding an entry here, not copying another resource block.
# The breakglass group is excluded from every policy (the module refuses an empty exclusion list).
locals {
  ca_policies = {
    # Every user, every resource, must complete MFA. Already enforced in the tenant: stays ON.
    require_mfa_all_users = {
      display_name      = "Require MFA for all users"
      state             = "enabled"
      client_app_types  = ["all"]
      included_users    = ["All"]
      included_roles    = null
      built_in_controls = ["mfa"]
    }

    # Block legacy protocols (Exchange ActiveSync and "other clients") that can't do MFA.
    # Report-only: impact shows in sign-in logs, nothing is blocked yet.
    block_legacy_auth = {
      display_name      = "Block legacy authentication"
      state             = "enabledForReportingButNotEnforced"
      client_app_types  = ["exchangeActiveSync", "other"]
      included_users    = ["All"]
      included_roles    = null
      built_in_controls = ["block"]
    }

    # Anyone holding a privileged admin role must complete MFA. Report-only.
    require_mfa_admins = {
      display_name      = "Require MFA for admin roles"
      state             = "enabledForReportingButNotEnforced"
      client_app_types  = ["all"]
      included_users    = null
      included_roles    = values(local.admin_role_template_ids)
      built_in_controls = ["mfa"]
    }

    # Every user, every resource, must sign in from a device Intune marks as compliant. Report-only:
    # the sign-in logs show who would be blocked before anything is enforced.
    require_compliant_device = {
      display_name      = "Require compliant device"
      state             = "enabledForReportingButNotEnforced"
      client_app_types  = ["all"]
      included_users    = ["All"]
      included_roles    = null
      built_in_controls = ["compliantDevice"]
    }
  }
}

module "ca_policy" {
  source   = "./modules/ca-policy"
  for_each = local.ca_policies

  display_name      = each.value.display_name
  state             = each.value.state
  client_app_types  = each.value.client_app_types
  included_users    = each.value.included_users
  included_roles    = each.value.included_roles
  excluded_groups   = [azuread_group.ca_exclude_breakglass.object_id]
  built_in_controls = each.value.built_in_controls
}
