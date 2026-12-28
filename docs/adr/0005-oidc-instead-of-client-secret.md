# 0005: Sign in to Entra with OIDC, not a client secret

**Status:** Accepted (Phase 2)

## Context

The pipeline needs to sign in to Entra as the Terraform app registration. The usual shortcut is to store a client secret in GitHub. A stored secret can leak, it has to be rotated, and anyone who has it can use the app from anywhere until it expires.

## Decision

Use workload identity federation. Each run asks GitHub for a short-lived OIDC token. A federated credential on the app registration trusts tokens from this repository only, and only in three contexts: pull requests, the `production` environment, and the `drift-check` environment. Entra swaps the token for an access token that lasts about an hour.

The federated credentials use GitHub's immutable subject format, which includes the numeric owner and repository IDs.

## Options considered

- **Client secret in GitHub.** Quick to set up, but it's a long-lived credential sitting in another system.
- **Certificate.** Better than a secret, but still something to store and rotate.
- **OIDC federation (chosen).** Nothing is stored. A token is only good for about an hour, and only for this repository.

## Consequences

- No Entra secret exists in GitHub.
- Each job gets its own federated credential, so the pull request plan can't use the production environment's trust.
- The older name-only subject (`repo:owner/name:...`) could be matched by a different repository if this one were renamed or deleted and the name reused. The immutable subject removes that risk.
- The app still has only the Graph permissions it needs. OIDC changes how it signs in, not what it is allowed to do.
