# 0007: One reusable module, with moved blocks

**Status:** Accepted (Phase 2)

## Context

After Phase 1, the three policies were three copied resource blocks. Adding a policy meant copying one, and nothing stopped a copy from leaving out the breakglass exclusion.

## Decision

Build one module, `modules/ca-policy`, for a single Conditional Access policy, and call it with `for_each` over a map of policies in `policies.tf`. The module:

- defaults to report-only, and
- refuses an empty exclusion list.

Moving resources into a module changes their address in state. Without help, Terraform reads that as "delete the old policy, create a new one". That would briefly remove Require MFA for all users, which is enforced. `moved` blocks in `moved.tf` tell Terraform each policy is the same object at a new address.

## Options considered

- **Keep separate resource blocks.** Simple to read, easy to copy wrong.
- **Module without moved blocks.** Clean code, but the plan destroys and recreates live policies.
- **Module with moved blocks (chosen).** The pull request #5 plan showed 3 moved, 0 to add, 0 to change, 0 to destroy.

## Consequences

- A new policy is one map entry. The fourth policy, Require compliant device, was added that way in pull request #8. Its plan showed 1 to add and nothing else.
- The guardrails are checked by the module's input validation and by the tests in `tests/`.
- The `moved` blocks stay in the repo. They're harmless once applied, and they keep the history readable.
