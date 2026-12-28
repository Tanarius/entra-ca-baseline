# entra-ca-baseline

A Microsoft Entra ID **Conditional Access baseline managed as code with Terraform**, built in a lab tenant as a hands-on way to learn Terraform and identity-as-code.

> **Status:** Phase 1 and Phase 2 are done. Phase 1 brought the existing policies under Terraform from a laptop. Phase 2 moved state to HCP Terraform and put every change through a GitHub Actions pipeline that signs in to Entra with OIDC, so no Entra secret is stored in GitHub. Drift detection and adding a policy through the module were both tested against the live tenant (see [Tested against the live tenant](#tested-against-the-live-tenant)). The lab tenant is torn down on December 28, 2026, when its trial ends.

## What it manages

| Policy | State | What it does |
|---|---|---|
| Require MFA for all users | **On** (already enforced in the tenant) | Every user, every resource, must complete MFA. Breakglass is excluded. |
| Block legacy authentication | Report-only | Blocks Exchange ActiveSync and "other clients" (protocols that can't do MFA). Breakglass is excluded. |
| Require MFA for admin roles | Report-only | Targets six privileged directory roles. Breakglass is excluded. |
| Require compliant device | Report-only (added in Phase 2) | Every user, every resource, must sign in from a device Intune marks as compliant. Breakglass is excluded. |

The first two policies were built by hand in the Entra admin center. They were **imported** into Terraform rather than recreated, so Terraform took ownership without duplicating them. The third was created by Terraform in Phase 1, and the fourth was added through a pull request in Phase 2.

## Safety choices

- **Report-only for anything new.** New policies use `enabledForReportingButNotEnforced`, so their impact shows up in the sign-in logs before anything is enforced. The one policy already on stays on.
- **Breakglass is always excluded.** An emergency-access account sits outside every policy so the tenant can never be fully locked out. It is excluded through a dedicated group (`CA - Exclude - Breakglass`). During the switch the direct user exclusion was kept alongside the group, so breakglass stayed outside every policy the whole time. Once the group was in place everywhere, the direct exclusion was removed.
- **A separate, least-privilege app.** Terraform signs in as its own app registration with only the Graph permissions it needs (`Policy.ReadWrite.ConditionalAccess`, `Policy.Read.All`, `Group.ReadWrite.All`), not as a person's admin account.
- **No secrets or tenant details in git.** Locally, credentials come from the `ARM_CLIENT_ID`, `ARM_TENANT_ID` and `ARM_CLIENT_SECRET` environment variables. In the pipeline there is no Entra secret at all (see [Pipeline](#pipeline)). Tenant-specific IDs live in a gitignored `terraform.tfvars` or in GitHub repository variables. State lives in HCP Terraform, not in git.

## Files

| File | Purpose |
|---|---|
| `providers.tf` | Pins the `hashicorp/azuread` provider to `~> 3.0` and points state at the HCP Terraform workspace (`cloud` block). The empty provider block reads credentials from the environment. |
| `.github/workflows/` | `terraform.yml` (check, plan on PRs, gated apply), `drift.yml` (daily drift detection), `destroy.yml` (gated teardown). |
| `.tflint.hcl` | Linter config: the Terraform plugin's recommended rules. |
| `.github/dependabot.yml` | Weekly update PRs for the GitHub Actions and the azuread provider. |
| `.github/pull_request_template.md` | Safety checklist every change is reviewed against. |
| `.terraform.lock.hcl` | Locks the exact provider version and checksum so every run uses the same build. |
| `variables.tf` | Declares `breakglass_object_id` with no default, so Terraform won't run without it. |
| `terraform.tfvars.example` | Placeholder showing which values to supply. Copy it to `terraform.tfvars`. |
| `policies.tf` | The four Conditional Access policies as a `locals` map, passed to the module with `for_each`. |
| `modules/ca-policy/` | Reusable module for one Conditional Access policy. Defaults to report-only and refuses an empty exclusion list, so no policy can ship without the breakglass group. |
| `moved.tf` | `moved` blocks that told Terraform the existing policies now live inside the module, so it moved them in state instead of destroying and recreating them. |
| `groups.tf` | The `CA - Exclude - Breakglass` security group and its breakglass member. |
| `outputs.tf` | Each policy's display name and state, readable with `terraform output`. |
| `locals.tf` | Readable map of the six admin role template IDs, verified against Microsoft's built-in roles reference. |
| `tests/` | Offline `terraform test` files with a mock provider. They check that every policy excludes breakglass, that only one policy is enforced, and the module's guardrails. See [Tests](#tests). |
| `docs/adr/` | Architecture decision records: why each major choice was made, what else was considered, and the trade-offs. |

## Pipeline

Changes go through a pull request, the same way a team would run it. Nothing in the tenant changes until I approve it.

```mermaid
flowchart LR
    PR[Pull request] --> C[check<br/>fmt, validate, test, tflint<br/>no credentials]
    C --> P[plan<br/>OIDC sign-in<br/>summary posted to PR]
    P --> M[Merge to main]
    M --> A[apply<br/>manual run]
    A --> G{Approval<br/>production env}
    G -->|approved| T[(Entra tenant)]
    S[Daily schedule] --> D[drift check<br/>plan only] -->|differences| I[Issue opened]
    P -. state + lock .- H[(HCP Terraform)]
    A -. state + lock .- H
    D -. state + lock .- H
```

| Workflow | Runs on | What it does |
|---|---|---|
| `terraform.yml` / check | Every pull request and push | `fmt -check`, `init -backend=false`, `validate`, `terraform test`, `tflint`. Needs no token or secret, so it is safe on any PR. |
| `terraform.yml` / plan | Pull requests from this repo (Dependabot PRs skip it, since they get no access to secrets) | Signs in with OIDC, runs `plan`, and keeps one comment on the PR updated with the summary line and resource addresses. The raw plan is never posted, because the repo is public and it shows object IDs. |
| `terraform.yml` / apply | Manual (`workflow_dispatch`) on `main` | Waits for approval in the `production` environment, then applies exactly the plan it just showed. Apply never runs on a pull request. |
| `drift.yml` | Daily, or manual | Plan with `-detailed-exitcode`. If the tenant no longer matches the code (someone edited a policy in the portal), it opens an issue labelled `drift`, and closes it once the drift is gone. |
| `destroy.yml` | Manual, with a typed confirmation | Teardown before the lab tenant's trial ends. Same approval gate as apply. |

**How it signs in to Entra.** The runner asks GitHub for a short-lived OIDC token. A federated credential on the Terraform app registration trusts tokens from this repository, and only in three contexts: pull requests, the `production` environment, and the `drift-check` environment. Entra swaps the token for an access token that lasts about an hour. No Entra client secret is stored in GitHub.

The federated credentials use GitHub's **immutable subject** format, which includes the numeric owner and repository IDs, for example `repo:Tanarius@<owner-id>/entra-ca-baseline@<repo-id>:environment:production`. A name-only subject (`repo:Tanarius/entra-ca-baseline:...`) could later be matched by a different repository if this one were renamed or deleted and the name reused. The IDs are never reused, so the trust stays tied to this exact repository.

**Where state lives.** An HCP Terraform workspace in Local execution mode: it stores and locks the state, and Terraform itself runs on the runner. A CI runner is a fresh machine every time, so it can't use state from a laptop, and the lock stops two runs writing at once. The runner reaches HCP Terraform with an API token stored as a GitHub secret. That is the one secret in the setup, and it reaches state storage only, not Entra. In a Microsoft-only shop, Azure Storage with Entra auth would remove that secret too.

**Settings it needs** (none of these are in the repo):

| Where | Name | Notes |
|---|---|---|
| Entra, Terraform app, federated credentials | Pull request; Environment `production`; Environment `drift-check` | Issuer `https://token.actions.githubusercontent.com`, audience `api://AzureADTokenExchange`, immutable subjects |
| GitHub repository variables | `ARM_CLIENT_ID`, `ARM_TENANT_ID`, `BREAKGLASS_OBJECT_ID` | Identifiers, not credentials. Variables are not masked, so they appear in the Actions logs, which are public on a public repo. In a production repo I would store them as secrets so the logs hide them. |
| GitHub repository secret | `TF_API_TOKEN` | HCP Terraform token for state |
| GitHub environment `production` | Required reviewer, `main` only, no admin bypass | Gates apply and destroy |
| GitHub environment `drift-check` | `main` only | Plan-only drift detection |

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

Local runs were how Phase 1 was built. Since Phase 2, changes go through a pull request and the pipeline instead, and a local `plan` is only used to check that a laptop matches `main`.

## Tests

`terraform test` runs in the check job on every push and pull request. A mock `azuread` provider stands in for Entra, so the tests need no credentials and never touch a tenant.

| Test file | What it checks |
|---|---|
| `tests/baseline.tftest.hcl` | Every policy excludes the breakglass group, and the breakglass user is its member. Only Require MFA for all users is enforced; every other policy is report-only. A breakglass ID with capitals, or one that isn't a GUID, is rejected. |
| `tests/module_guardrails.tftest.hcl` | The `ca-policy` module defaults to report-only, passes exclusion groups through unchanged, and refuses an empty exclusion list or an unknown state. |

If a change breaks one of these rules, the check fails before anyone reviews the pull request. Turning on another policy means updating the "only one enforced" test in the same pull request, on purpose. Why mocks and not the live tenant: [ADR 0009](docs/adr/0009-offline-policy-tests.md).

## Why it's built this way

Each major choice has a short decision record in [docs/adr](docs/adr/README.md): importing instead of recreating, the breakglass group, report-only first, HCP Terraform for state, OIDC instead of a secret, the approval gate, the module with moved blocks, drift detection, and the offline tests.

## Tested against the live tenant

### Drift detection

To prove the drift check works, I made an unreviewed change in the portal and let the pipeline find it.

1. In the Entra admin center, I opened **Require MFA for admin roles** and added a seventh role, Helpdesk Administrator, then saved. This is the kind of quick portal edit that skips review. The policy is report-only, so nothing was enforced on anyone.
2. I ran the `drift` workflow by hand from the Actions tab. Its plan exited with code 2 (differences found), and it opened issue [#7](https://github.com/Tanarius/entra-ca-baseline/issues/7), labelled `drift`. The issue names the policy and the attribute that changed (`included_roles`) without posting any role or object IDs. It reads "removed" because applying the code would take the extra role back out.
3. I reverted the edit in the portal, which is one of the two fixes the issue offers. The other is to run the apply workflow and let the code put the tenant back.
4. I ran `drift` again. The plan came back clean, and the workflow commented on the issue and closed it.

![The portal edit: a seventh role added outside of Terraform](docs/screenshots/10-drift-portal-edit.png)

![Issue #7: opened by the drift check, then closed once the tenant matched the code again](docs/screenshots/11-drift-issue-opened-and-closed.png)

Terraform does not stop someone with the Conditional Access Administrator role from editing a policy in the portal. It finds the change on the next run. To prevent edits outright, keep that role to very few people and make it eligible through PIM rather than permanently assigned.

### Adding a policy through the module

The module was built so that a new policy is one map entry instead of a copied resource block. To prove it, I added a fourth policy the same way a team member would.

1. I added a `require_compliant_device` entry to `ca_policies` in `policies.tf`: every user, every resource, grant control `compliantDevice`, report-only. The module supplied the breakglass group exclusion and checked the inputs.
2. I opened pull request [#8](https://github.com/Tanarius/entra-ca-baseline/pull/8). The check job passed, and the plan comment showed 1 to add, 0 to change, 0 to destroy, so no existing policy was touched.
3. I merged it, started the apply workflow on `main`, and approved it in the `production` environment. The apply created the policy in report-only.

![Pull request #8 plan: 1 to add, nothing changed or destroyed](docs/screenshots/12-new-policy-plan.png)

![The four policies in the Entra admin center after the apply](docs/screenshots/13-four-policies-in-entra.png)

### Cross-check with my MCP server

After the apply, I ran the `conditional_access_summary` tool from my [m365-admin MCP server](#related) against the same tenant. It reads the policies through Microsoft Graph and has no connection to Terraform, so it is an independent check that the tenant matches the code.

| Policy | State it reported | Grant control | Exclusions |
|---|---|---|---|
| Require MFA for all users | enabled | mfa | 1 (the breakglass group) |
| Block legacy authentication | report-only | block | 1 |
| Require MFA for admin roles | report-only | mfa | 1 |
| Require compliant device | report-only | compliantDevice | 1 |

It also reported that MFA is required for all users, and that legacy authentication is **not** blocked yet because that policy is still report-only. That matches the design: the next real step would be reviewing the report-only sign-in logs and turning the legacy auth block on.

## Screenshots

### Phase 1: the baseline as code

Taken after all three policies were applied from a laptop. Before the lab started, only the first two existed (built by hand) and breakglass was excluded as a single user. Phase 2 later removed the direct user exclusion, so the group is now the only exclusion point.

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

### Phase 2: the pipeline

**A plan on every pull request:** the module refactor. Three policies moved into one reusable module, renamed in state, and nothing destroyed or rebuilt in the tenant. Reviewers see exactly what will change before anyone approves.

![Pull request plan comment: 3 moved, 0 to destroy](docs/screenshots/06-pr-plan-moved.png)

**Nothing applies without approval:** the apply job waits on the `production` environment until a reviewer approves it, and it only runs from `main`.

![Apply run approved through the production environment](docs/screenshots/07-apply-approval-gate.png)

**The pipeline runs, every time:** formatting, linting and validation on every push, a plan on every pull request, a gated apply on main.

![GitHub Actions runs](docs/screenshots/08-actions-runs.png)

**No stored secret:** GitHub signs in to Entra with federated credentials, one per job (pull request, production apply, drift check). Each run gets a short-lived token, and Entra only trusts runs from this repository.

![Federated credentials on the terraform-ca app](docs/screenshots/09-federated-credentials.png)

## Roadmap

- [x] **Provider:** azuread v3, credentials from environment variables
- [x] **Variables:** breakglass Object ID as an input, with an example file
- [x] **Import the two existing policies:** `import` blocks plus `terraform plan -generate-config-out`, tidied into `policies.tf` until `plan` reports no changes
- [x] **Breakglass exclusion group:** `groups.tf` with the group and its member, added to both policies alongside the direct user exclusion
- [x] **Require MFA for admins:** new report-only policy targeting the six admin role template IDs (Global, Privileged Role, Security, Conditional Access, Exchange and User Administrator), held in a readable `locals.tf` map
- [x] **Outputs:** each policy's name and state as outputs
- [x] **Cross-check with my own tooling:** compare the deployed policies against the `conditional_access_summary` tool in my [m365-admin MCP server](#related), so a second, independent reader confirms the code matches the tenant
- [x] **Screenshots** (after state; the before state is described above)
- [x] **Remote state:** HCP Terraform workspace in Local execution mode, local state migrated, `plan` still reports no changes
- [x] **Pipeline:** GitHub Actions with OIDC sign-in (immutable subjects), plan comment on every pull request, apply gated behind approval in a `production` environment
- [x] **Drift detection:** daily scheduled plan that opens an issue when the tenant no longer matches the code, tested live with a portal edit (issue #7)
- [x] **Reusable module:** one `ca-policy` module called with `for_each`, existing policies moved in state with `moved` blocks (plan showed 3 moved, 0 to destroy)
- [x] **Add a policy through the module:** a fourth, report-only policy (require compliant device) added as one map entry through pull request #8, applied after approval
- [x] **Finish the breakglass switch:** remove the direct user exclusion so the group is the only exclusion, and confirm with `plan`
- [ ] **Teardown:** `terraform destroy` before the lab tenant's trial ends

## Related

This lab pairs with my **m365-admin MCP server**, a set of read-only Microsoft 365 admin tools (Conditional Access summary, users without MFA, privileged users, risky app consents and more) that an AI assistant can call. Terraform is the *write* side (declare the policies). The MCP server is the independent *read* side (audit what's actually deployed).

## Limits

- Entra ID **P1** only, so no risk-based (Identity Protection) policies.
- A **lab tenant**, not production. Real rollouts need staged report-only review, named locations and change control.
- **Require compliant device** is report-only on purpose. The lab has no Intune compliance policies or enrolled devices, so turning it on would block every sign-in except breakglass.
