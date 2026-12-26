variable "breakglass_object_id" {
  description = "Object ID of the emergency-access (breakglass) user. Excluded from every Conditional Access policy so the tenant can never be fully locked out."
  type        = string
}
