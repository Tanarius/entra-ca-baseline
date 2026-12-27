# One Conditional Access policy. The root module calls this once per policy with for_each,
# so every policy gets the same shape and the same safe defaults.
resource "azuread_conditional_access_policy" "this" {
  display_name = var.display_name
  state        = var.state

  conditions {
    client_app_types = var.client_app_types

    applications {
      included_applications = var.included_applications
    }

    users {
      included_users  = var.included_users
      included_roles  = var.included_roles
      excluded_groups = var.excluded_groups
    }
  }

  grant_controls {
    operator          = var.grant_operator
    built_in_controls = var.built_in_controls
  }
}
