locals {
  # Built-in Entra role template IDs. These are fixed by Microsoft and identical in every tenant.
  # Verified against "Microsoft Entra built-in roles" (learn.microsoft.com, permissions-reference) on 2026-12-19.
  admin_role_template_ids = {
    global_administrator             = "62e90394-69f5-4237-9190-012177145e10"
    privileged_role_administrator    = "e8611ab8-c189-46e8-94e1-60213ab1f814"
    security_administrator           = "194ae4cb-b126-40b2-bd5b-6091b380977d"
    conditional_access_administrator = "b1be1c3e-b65d-4f19-8427-f6fa0d97feb9"
    exchange_administrator           = "29232cdf-9323-42fd-ade2-1d097af3e4de"
    user_administrator               = "fe930be7-5e62-47db-91af-98c3a49a38b1"
  }
}
