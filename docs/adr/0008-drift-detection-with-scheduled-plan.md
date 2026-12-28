# 0008: Detect drift with a daily plan that opens an issue

**Status:** Accepted (Phase 2)

## Context

Terraform only knows about changes made through Terraform. Anyone with the Conditional Access Administrator role can still edit a policy in the portal, and the code would quietly stop matching the tenant.

## Decision

A `drift` workflow runs `terraform plan -detailed-exitcode` every day, and can also be run by hand.

- If the plan finds differences (exit code 2), it opens a GitHub issue labelled `drift`, or updates the one already open. The issue names the resource and the attribute that changed, without values.
- When a later run comes back clean, it comments on the issue and closes it.
- It runs in its own `drift-check` environment with its own federated credential, and it only plans. It never applies.

## Options considered

- **Alerts on the Entra audit log** (for example, Log Analytics and an alert rule). Faster, but it needs a Log Analytics workspace, and it only says something changed, not how it differs from the code.
- **Rely on the next pull request's plan.** Free, but drift could sit unnoticed for weeks.
- **Daily scheduled plan (chosen).** Uses the code as the source of truth and needs nothing new.

## Consequences

- I tested it live. I added a seventh role to a report-only policy in the portal and ran the workflow. It opened issue #7, naming `included_roles` on that policy. I reverted the edit and ran it again, and the issue closed itself.
- It catches drift, but it doesn't stop it. Preventing portal edits is an access question: keep Conditional Access Administrator to very few people, and make it eligible through PIM instead of permanently assigned.
- There are two ways to fix drift: revert it (in the portal, or by running apply), or accept it by updating the code through a pull request.
