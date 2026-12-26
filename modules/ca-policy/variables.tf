variable "display_name" {
  description = "Name shown in the Entra admin center."
  type        = string
}

variable "state" {
  description = "enabled, disabled, or enabledForReportingButNotEnforced (report-only). Defaults to report-only so a new policy can't enforce anything by accident."
  type        = string
  default     = "enabledForReportingButNotEnforced"

  validation {
    condition     = contains(["enabled", "disabled", "enabledForReportingButNotEnforced"], var.state)
    error_message = "state must be enabled, disabled or enabledForReportingButNotEnforced."
  }
}

variable "client_app_types" {
  description = "Client app types the policy applies to, for example [\"all\"] or [\"exchangeActiveSync\", \"other\"]."
  type        = list(string)
  default     = ["all"]
}

variable "included_applications" {
  description = "Applications the policy applies to."
  type        = list(string)
  default     = ["All"]
}

variable "included_users" {
  description = "Users to include, for example [\"All\"]. Leave null to target roles instead."
  type        = list(string)
  default     = null
}

variable "included_roles" {
  description = "Directory role template IDs to include. Leave null to target users instead."
  type        = list(string)
  default     = null
}

variable "excluded_groups" {
  description = "Groups to exclude. Must contain the breakglass exclusion group."
  type        = list(string)

  # Guardrail: no policy can ship without an exclusion, so breakglass can never be locked out.
  validation {
    condition     = length(var.excluded_groups) > 0
    error_message = "excluded_groups can't be empty: every policy must exclude the breakglass group."
  }
}

variable "grant_operator" {
  description = "How the built-in controls combine: OR or AND."
  type        = string
  default     = "OR"
}

variable "built_in_controls" {
  description = "Grant controls, for example [\"mfa\"] or [\"block\"]."
  type        = list(string)
}
