# One group holds every emergency-access account. Policies exclude the group,
# so adding a second breakglass account later needs no policy changes.
resource "azuread_group" "ca_exclude_breakglass" {
  display_name     = "CA - Exclude - Breakglass"
  description      = "Emergency-access accounts excluded from all Conditional Access policies. Managed by Terraform."
  security_enabled = true
}

resource "azuread_group_member" "breakglass" {
  group_object_id  = azuread_group.ca_exclude_breakglass.object_id
  member_object_id = var.breakglass_object_id
}
