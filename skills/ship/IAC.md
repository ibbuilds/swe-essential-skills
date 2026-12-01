# Infrastructure as code

Examples use Terraform or OpenTofu; apply the principles to Pulumi, CDK, CloudFormation or Bicep. Use the tool the repo already uses; do not introduce a new one.

## Before any command

Read the tool and provider versions, the backend and workspace, the account/project/region and the variables. Confirm the target from read-only evidence (`aws sts get-caller-identity`, `gcloud config list`, `terraform workspace show`), not from a directory name. A prompt that says "dev" can point at production credentials.

## Change flow

1. `fmt`, `validate`, then a linter and policy scan (tflint, checkov or trivy config, OPA) when installed. These are static: they prove syntax and some policy, not that the apply will work or that the permissions suffice.
2. **Plan, read it, save it.** `terraform plan -out=tfplan`, then apply exactly that file, so what was reviewed is what runs. Review in this order: destroys and replacements (`-/+`, "forces replacement"), stateful resources (databases, buckets, volumes, queues, keys), network exposure (`0.0.0.0/0`, public buckets), identity policy changes, then the rest. A renamed resource plans as destroy plus create: use a `moved` block or `state mv`. Add `prevent_destroy` or deletion protection to anything that holds data.
3. Plans and state can contain secrets: never upload them as public artifacts or paste them in a PR. Redact before sharing.
4. **Apply** through the project's pipeline with locking and an approval step, not from a laptop. Use `-target` only as a documented exception; it skips dependency checking and leaves the rest drifting.
5. **Verify the effect,** not the exit code: the resource exists with the intended settings, the workload can reach what it needs, and what must be denied is denied (try it). A clean plan afterwards shows the state matches; it does not show the application works.

## State

- Remote backend with locking and encryption, versioning enabled for recovery, access limited to the pipeline role and a few humans. One state per environment and per blast radius (network, data, app), so a bad apply cannot touch everything.
- State is the tool's map from declarations to real resources. Do not hand-edit it. Do not force-unlock, delete or recreate to make an error disappear: find who holds the lock, inspect the live resource, then import or repair through the documented command.
- Restoring an old state file does not restore resources; it can orphan or re-adopt the wrong ones and trigger destructive plans. Keep the previous version and the plan before any state surgery.
- If an apply fails midway, inspect what exists. Partial creation can leave billable or reachable resources even with a nonzero exit. Resume, repair, or clean up only resources whose ownership is established. Never rerun a destructive plan blindly.

## Drift

Compare three things: declarations, state, live resources (a scheduled `plan -refresh-only` or `plan -detailed-exitcode` surfaces drift). Then classify before fixing:

- **Emergency containment someone applied during an incident:** keep the protection, ask the incident owner whether to codify it, and make sure a routine apply cannot reopen the exposure.
- **Intended but unrecorded change:** add it to the code, with approval.
- **Accidental or unexplained change:** assess exposure and integrity, and treat possible compromise as a security incident before overwriting evidence.
- **Broken state mapping:** import the real resource instead of recreating it.

## Identity and access

- CI authenticates by OIDC federation to a role, not a stored access key. Use separate roles: a read-only role for `plan` on pull requests and a write role for `apply` that only the protected main branch and an approved environment can assume.
- Least privilege on every policy the code creates: specific actions on specific resource ARNs, conditions where available, no `*:*`, no wildcard principals. Start from what the workload calls and widen from denied-call logs; "AdministratorAccess" for the CI role is the failure mode to avoid.
- Secrets live in a secret manager and are referenced by ARN or name. `sensitive = true` hides a value in output, but it is still written to state.
- Tag every resource with owner, environment and cost center so orphans and spend are attributable.

## Reproducibility and environments

- Pin provider and module versions and commit the lock file (`.terraform.lock.hcl`). Pin the tool version in CI.
- One module, per-environment variable files; environments differ by values, not by copied code. Dev can be smaller, never structurally different from production for the things you test.
- Name the cost: before creating billable resources state the estimate and who cleans them up; use ephemeral environments with a time-to-live for tests, and confirm deletion afterwards.
- `*.tfvars` with secrets stay out of the repository; `.gitignore` the state, plan files and local `.terraform/`.
- Provisioning order must not be circular: do not require a secret store to create the identity that reads the secret store. Bootstrap the state bucket and the CI role once, by hand, and document it.

## Cleanup and destruction

Permission to read a plan is not permission to destroy. Destroys of shared or stateful resources need the owner's explicit approval, a recent backup that has been restored at least once, and the plan reviewed line by line.
