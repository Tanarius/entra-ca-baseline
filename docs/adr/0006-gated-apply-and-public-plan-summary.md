# 0006: Plan on every pull request, apply only after approval

**Status:** Accepted (Phase 2)

## Context

Changes to Conditional Access affect everyone who signs in. A change should be seen before it happens, and someone should agree to it. The repo is public, so anything the pipeline posts or logs is public too.

## Decision

- Every pull request gets a plan. The pipeline posts a summary as one pull request comment: the plan line, plus each resource and which attributes would change. It never posts values, because the raw plan shows object IDs.
- Apply runs only when started by hand, only from `main`, and only after a reviewer approves it in the `production` GitHub environment. Admin bypass is off.
- Apply uses the exact plan it just made, with nothing recalculated in between.
- The full plan and apply output goes nowhere, so object IDs don't end up in the public logs.

## Options considered

- **Apply automatically on merge to main.** Common, but merge and apply become one step, with no pause to look at the final plan.
- **Manual apply with an approval gate (chosen).** One more click, and a record of who approved what.

## Consequences

- In this lab, I'm the only reviewer, so I approve my own changes. In a team, a second person would approve. That's the two-person rule.
- Repository variables (client ID, tenant ID, breakglass object ID) are not masked, so they show up in the Actions logs. They're identifiers, not credentials. A production repo should store them as secrets so the logs hide them.
- The summary is built by `.github/scripts/plan-summary.jq` from `terraform show -json`.
