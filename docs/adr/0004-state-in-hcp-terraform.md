# 0004: Keep state in HCP Terraform

**Status:** Accepted (Phase 2)

## Context

In Phase 1, Terraform's state file lived on my PC. That works for one person on one machine. A GitHub Actions runner is a fresh machine every time, so it can't see a file on my laptop. Two runs at the same time could also overwrite each other's state.

## Decision

Move state to an HCP Terraform workspace (free tier) in Local execution mode. HCP Terraform only stores and locks the state. Terraform itself still runs on my PC or on the runner.

## Options considered

- **Keep state local.** No setup, but the pipeline can't work without shared state, and there's no lock.
- **Azure Storage with Entra auth.** The natural choice in a Microsoft shop. With OIDC, it would also remove the last stored secret. It needs an Azure subscription and a storage account set up first, which is more setup and cost for a lab that was being torn down within days.
- **HCP Terraform (chosen).** Free, built-in locking and state history, and a few minutes to set up.

## Consequences

- The runner reaches HCP Terraform with an API token stored as a GitHub secret. It's the one stored secret in the setup. It can read and write state, but it can't reach Entra.
- State moved with `terraform init`, which offered to migrate it. A `plan` right after showed no changes.
- In a production Microsoft environment, I'd use Azure Storage with Entra auth and drop the token.
