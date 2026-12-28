# 0003: New policies start in report-only

**Status:** Accepted

## Context

A Conditional Access policy that is wrong can block real people from signing in. Entra offers a report-only state: the policy is evaluated on every sign-in and the result is logged, but nothing is enforced.

## Decision

Every new policy starts in report-only (`enabledForReportingButNotEnforced`). The module uses it as the default, so a policy only gets enforced if someone sets that on purpose. The one policy that was already on (Require MFA for all users) stays on.

## Options considered

- **Turn new policies on right away.** Faster, but the first sign of a mistake is a locked-out user.
- **Report-only first (chosen).** The sign-in logs show who would have been blocked before anyone is.

## Consequences

- Three of the four policies are report-only and protect nothing yet. Legacy authentication, for example, is not actually blocked. My MCP server's `conditional_access_summary` tool reports exactly that.
- Turning a policy on is a separate, reviewed change: review its report-only results in the sign-in logs, then change `state` through a pull request.
- Require compliant device must stay report-only in this lab. There are no Intune compliance policies or enrolled devices, so turning it on would block every sign-in except breakglass.
