variable "breakglass_object_id" {
  description = "Object ID of the emergency-access (breakglass) user. Excluded from every Conditional Access policy so the tenant can never be fully locked out."
  type        = string
}

variable "require_mfa_policy_id" {
  description = "ID (bare GUID) of the existing portal-built 'Require MFA for all users' policy. Used only to import it into state."
  type        = string
}

variable "block_legacy_auth_policy_id" {
  description = "ID (bare GUID) of the existing portal-built 'Block legacy authentication' policy. Used only to import it into state."
  type        = string
}
