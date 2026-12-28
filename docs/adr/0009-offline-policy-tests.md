# 0009: Test the guardrails offline with a mock provider

**Status:** Accepted (Phase 2)

## Context

The plan comment shows what will change, but a reviewer still has to notice a mistake, like a policy missing the breakglass exclusion or a new policy that's enforced. The most important rules should fail the build on their own.

## Decision

Use `terraform test` with a mock `azuread` provider. The mock stands in for Entra, so the tests need no credentials and never touch a tenant. They run in the check job on every push and pull request.

`tests/baseline.tftest.hcl` checks the whole configuration:

- every policy excludes the breakglass group, and the breakglass user is its member;
- only Require MFA for all users is enforced, and every other policy is report-only;
- a breakglass object ID with capitals, or one that isn't a GUID, is rejected.

`tests/module_guardrails.tftest.hcl` checks the module on its own:

- a policy created without a state is report-only;
- the exclusion groups are passed through unchanged;
- an empty exclusion list is refused;
- an unknown state is refused.

## Options considered

- **Rely on review alone.** Works until someone misses it.
- **Test against the live tenant.** Real, but it needs credentials in the check job, and test runs would create real policies.
- **Policy-as-code tools such as OPA or Checkov.** Powerful, but another tool and language to learn and maintain. `terraform test` is built into Terraform and uses HCL.
- **Offline `terraform test` with mocks (chosen).** Fast, free, and safe on any pull request.

## Consequences

- A change that breaks one of these rules fails before anyone reviews it.
- Mocks don't prove Entra will accept a policy. The plan job and the approved apply still do that.
- The "only one enforced policy" test is meant to be updated on purpose. Turning on another policy means changing the test in the same pull request, so the change can't slip through unnoticed.
