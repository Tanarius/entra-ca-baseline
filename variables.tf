variable "breakglass_object_id" {
  description = "Object ID of the emergency-access (breakglass) user. Excluded from every Conditional Access policy so the tenant can never be fully locked out."
  type        = string

  # Entra stores object IDs as lowercase GUIDs. A value with capitals, spaces or a stray
  # character makes Terraform think the exclusion changed, so reject it up front.
  validation {
    condition     = can(regex("^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$", var.breakglass_object_id))
    error_message = "breakglass_object_id must be a lowercase GUID with no spaces, exactly as Entra shows the user's Object ID."
  }
}
