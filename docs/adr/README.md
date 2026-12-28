# Architecture decision records

Short notes on the main choices in this repo: what I decided, what else I considered, and what it costs. Each one is written so someone new to the repo can see why it looks the way it does, not just what it does.

| # | Decision | Status |
|---|---|---|
| [0001](0001-import-existing-policies.md) | Import the existing policies instead of recreating them | Accepted |
| [0002](0002-breakglass-excluded-by-group.md) | Exclude breakglass through a group, not by user | Accepted |
| [0003](0003-report-only-first.md) | New policies start in report-only | Accepted |
| [0004](0004-state-in-hcp-terraform.md) | Keep state in HCP Terraform | Accepted |
| [0005](0005-oidc-instead-of-client-secret.md) | Sign in to Entra with OIDC, not a client secret | Accepted |
| [0006](0006-gated-apply-and-public-plan-summary.md) | Plan on every pull request, apply only after approval | Accepted |
| [0007](0007-module-with-moved-blocks.md) | One reusable module, with moved blocks | Accepted |
| [0008](0008-drift-detection-with-scheduled-plan.md) | Detect drift with a daily plan that opens an issue | Accepted |
| [0009](0009-offline-policy-tests.md) | Test the guardrails offline with a mock provider | Accepted |

Format: Context, Decision, Options considered, Consequences. Written in December 2026, during Phase 1 and Phase 2 of the lab.
