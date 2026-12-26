# entra-ca-baseline

A Microsoft Entra ID **Conditional Access baseline managed as code with Terraform**, built in a lab tenant as a hands-on way to learn Terraform and identity-as-code.

> **Status: in progress.** Phase 1 is done: all three policies are managed by Terraform, breakglass is excluded via a dedicated group, and `terraform plan` reports no changes. Phase 2 adds remote state in HCP Terraform and a GitHub Actions pipeline that signs in to Entra with OIDC (no client secret in GitHub). See [Roadmap](#roadmap).

## What it manages

| Policy | State | What it does |
|---|---|---|
| Require MFA for all users | **On** (already enforced in the tenant) | Every user, every resource, must complete MFA. Breakglass is excluded. |
| Block legacy authentication | Report-only | Blocks Exchange ActiveSync and "other clients" (protocols that can't do MFA). Breakglass is excluded. |
| Require MFA for admin roles | Report-only (new) | Targets six privileged directory roles. Breakglass is excluded. |

The first two policies were built by hand in the Entra admin center. They were **imported** into Terraform rather than recreated, so Terraform took ownership without duplicating them.

## Safety choices

- **Report-only for anything new.** New policies use `enabledForReportingButNotEnforced`, so their impact shows up in the sign-in logs before anything is enforced. The one policy already on stays on.
- **Breakglass is always excluded.** An emergency-access account sits outside every policy so the tenant can never be fully locked out. It is excluded through a dedicated group (`CA - Exclude - Breakglass`). The direct user exclusion is kept alongside the group for now, so breakglass is never covered at any point during the switch.
- **A separate, least-privilege app.** Terraform signs in as its own app registration with only the Graph permissions it needs (`Policy.ReadWrite.ConditionalAccess`, `Policy.Read.All`, `Group.ReadWrite.All`), not as a person's admin account.
- **No secrets or tenant details in git.** Locally, credentials come from the `ARM_CLIENT_ID`, `ARM_TENANT_ID` and `ARM_CLIENT_SECRET` environment variables. In the pipeline there is no Entra secret at all (see [Pipeline](#pipeline)). Tenant-specific IDs live in a gitignored `terraform.tfvars` or in GitHub repository variables. State lives in HCP Terraform, not in git.

## Files

| File | Purpose |
|---|---|
| `providers.tf` | Pins the `hashicorp/azuread` provider to `~> 3.0` and points state at the HCP Terraform workspace (`cloud` block). The empty provider block reads credentials from the environment. |
| `.github/workflows/terraform.yml` | The pipeline: format, init and validate on every change, a plan posted to each pull request, and an apply that only runs manually after approval. |
| `.terraform.lock.hcl` | Locks the exact provider version and checksum so every run uses the same build. |
| `variables.tf` | Declares `breakglass_object_id` with no default, so Terraform won't run without it. |
| `terraform.tfvars.example` | Placeholder showing which values to supply. Copy it to `terraform.tfvars`. |
| `policies.tf` | The three Conditional Access policies. |
| `groups.tf` | The `CA - Exclude - Breakglass` security group and its breakglass member. |
| `outputs.tf` | Prints each policy's display name and state after every apply (`terraform output` any time). |
| `locals.tf` | Readable map of the six admin role template IDs, verified against Microsoft's built-in roles reference. |

## Pipeline

Changes go through a pull request, the same way a team would run it.

1. **Every pull request and push:** `terraform fmt -check`, `init` and `validate`.
2. **Pull requests:** `terraform plan`, then a short comment on the PR with the summary line and the resource addresses. The repo is public, so the raw plan (which shows object IDs) is never posted.
3. **Apply:** manual only (`workflow_dispatch` on `main`), in a GitHub environment named `production` that requires my approval. Apply never runs on a pull request.

**How it signs in.** The runner asks GitHub for a short-lived OIDC token. A federated credential on the Terraform app registration trusts tokens from this repo, only for pull requests and the `production` environment. Entra swaps the token for an access token that lasts about an hour. No client secret is stored in GitHub.

**Where state lives.** An HCP Terraform workspace in Local execution mode: it stores and locks the state, and Terraform itself runs on the runner. A CI runner is a fresh machine every time, so it can't use state from a laptop, and the lock stops two runs writing at once. The runner reaches HCP Terraform with an API token stored as a GitHub secret. That is the one secret in the setup, and it reaches state storage only, not Entra.

**Settings it needs** (none of these are in the repo):

| Where | Name | Notes |
|---|---|---|
| Entra, Terraform app, federated credentials | Pull request, and Environment `production` | Issuer `https://token.actions.githubusercontent.com`, audience `api://AzureADTokenExchange` |
| GitHub repository variables | `ARM_CLIENT_ID`, `ARM_TENANT_ID`, `BREAKGLASS_OBJECT_ID` | Identifiers, not credentials |
| GitHub repository secret | `TF_API_TOKEN` | HCP Terraform token for state |
| GitHub environment | `production` | Required reviewer: me |

## How to run

```powershell
# 1. Set ARM_CLIENT_ID, ARM_TENANT_ID and ARM_CLIENT_SECRET as environment variables
# 2. Supply tenant-specific values
Copy-Item terraform.tfvars.example terraform.tfvars   # then edit it
# 3. Sign in to HCP Terraform once (stores a token on this machine), then initialise, preview, apply
terraform login
terraform init
terraform plan
terraform apply
```

Always read `terraform plan` before applying, and confirm breakglass stays excluded from every policy.

## Screenshots

Taken after all three policies were applied. Before the lab started, only the first two existed (built by hand) and breakglass was excluded as a single user.

**The baseline in the portal:** one policy enforced, two report-only.

![Conditional Access policy list](docs/screenshots/01-policy-list.png)

**Require MFA for all users:** On, with breakglass excluded both directly and through the group.

![Require MFA for all users: exclusions](docs/screenshots/02-mfa-all-users-exclusions.png)

**Require MFA for admin roles:** report-only, six roles, breakglass group excluded.

![Require MFA for admin roles](docs/screenshots/03-mfa-admin-roles.png)

**The breakglass exclusion group:** one member, managed by Terraform.

![CA - Exclude - Breakglass group](docs/screenshots/04-breakglass-group.png)

**Code and tenant in sync:** `terraform plan` after the final apply.

![terraform plan: no changes](docs/screenshots/05-plan-no-changes.png)

## Roadmap

- [x] **Provider:** azuread v3, credentials from environment variables
- [x] **Variables:** breakglass Object ID as an input, with an example file
- [x] **Import the two existing policies:** `import` blocks plus `terraform plan -generate-config-out`, tidied into `policies.tf` until `plan` reports no changes
- [x] **Breakglass exclusion group:** `groups.tf` with the group and its member, added to both policies alongside the direct user exclusion
- [x] **Require MFA for admins:** new report-only policy targeting the six admin role template IDs (Global, Privileged Role, Security, Conditional Access, Exchange and User Administrator), held in a readable `locals.tf` map
- [x] **Outputs and drift:** each policy's name and state as outputs, plus a drift demo (change a setting in the portal and watch `plan` catch it)
- [x] **Cross-check with my own tooling:** compare the deployed policies against the `conditional_access_summary` tool in my [m365-admin MCP server](#related), so a second, independent reader confirms the code matches the tenant
- [x] **Screenshots** (after state; the before state is described above)
- [ ] **Remote state:** HCP Terraform workspace in Local execution mode, local state migrated, `plan` still reports no changes
- [ ] **Pipeline:** GitHub Actions with OIDC sign-in, plan comment on every pull request, apply gated behind approval in a `production` environment
- [ ] **Reusable module:** one `ca-policy` module called with `for_each`, existing policies moved in state with `moved` blocks (plan shows 0 to destroy)
- [ ] **Finish the breakglass switch:** remove the direct user exclusion so the group is the only exclusion, and confirm with `plan`
- [ ] **Teardown:** `terraform destroy` before the lab tenant's trial ends

## Related

This lab pairs with my **m365-admin MCP server**, a set of read-only Microsoft 365 admin tools (Conditional Access summary, users without MFA, privileged users, risky app consents and more) that an AI assistant can call. Terraform is the *write* side (declare the policies). The MCP server is the independent *read* side (audit what's actually deployed).

## Limits

- Entra ID **P1** only, so no risk-based (Identity Protection) policies.
- A **lab tenant**, not production. Real rollouts need staged report-only review, named locations, device compliance and change control.
