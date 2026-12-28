# 0001: Import the existing policies instead of recreating them

**Status:** Accepted (Phase 1)

## Context

Two Conditional Access policies already existed in the tenant, built by hand in the Entra admin center: Require MFA for all users (on) and Block legacy authentication (report-only). I wanted Terraform to manage them.

## Decision

Bring them under Terraform with `import` blocks and `terraform plan -generate-config-out`, then tidy the generated code until `plan` reported no changes.

## Options considered

- **Delete them and let Terraform create new ones.** Simple code, but for a short time the tenant would have no MFA policy at all. That's not acceptable for a policy that is enforced.
- **Write new policies beside the old ones, then delete the old ones.** No gap, but two copies of the same policy for a while, and the sign-in logs get harder to read.
- **Import (chosen).** Terraform takes ownership of the policies that are already there. Nothing in the tenant changes.

## Consequences

- "No changes" from `plan` after the import is the proof that the code matches the tenant exactly.
- The generated code was noisy and needed cleanup by hand.
- The `import` blocks were deleted once the import was done, since they only need to run once.
