# 0002: Exclude breakglass through a group, not by user

**Status:** Accepted (Phase 1, finished in Phase 2)

## Context

Every Conditional Access policy has to leave an emergency-access (breakglass) account out, so a bad policy can never lock everyone out of the tenant. At the start, breakglass was excluded as a single user, directly on each policy.

## Decision

Create a security group, `CA - Exclude - Breakglass`, managed by Terraform, and exclude that group from every policy. The breakglass user is its only member.

During the switch, each policy excluded both the user and the group, so breakglass stayed outside every policy the whole time. Once the group was on every policy, the direct user exclusion was removed (pull request #2).

## Options considered

- **Exclude the user directly on each policy.** Works for one account, but adding a second breakglass account means editing every policy.
- **Group exclusion (chosen).** One place to manage. A second breakglass account is one group membership, with no policy changes.

## Consequences

- The group is now a sensitive object. Anyone who can add members to it can exclude themselves from Conditional Access. In a real tenant, it should be a role-assignable group, or protected with a restricted management administrative unit, and membership changes should alert someone.
- The module refuses to create a policy with an empty exclusion list (see [0007](0007-module-with-moved-blocks.md)), and the tests check that every policy excludes this group (see [0009](0009-offline-policy-tests.md)).
