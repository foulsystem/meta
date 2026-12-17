# PLAN — foulsystem meta repo

Infrastructure-as-code for the `foulsystem` GitHub organization: OpenTofu +
[`integrations/github`](https://github.com/integrations/terraform-provider-github)
provider, state in an existing OVHcloud S3 bucket.

## Decisions to settle before step 1

| # | Decision | Options | Chosen |
|---|----------|---------|--------|
| D1 | OVH bucket name + region | existing bucket, region slug | existing bucket; identifying values live only in gitignored `backend.hcl` + CI secrets |
| D2 | GitHub auth | PAT vs GitHub App | PAT |
| D3 | Scope of management | repos only / + teams & members / + org settings | all |
| D4 | Apply path | local vs CI | GitHub Actions: plan on PR, apply on `main`; local only for bootstrap (steps 1–4) |
| D5 | State locking | native S3 lockfile vs none | none — serialized by an Actions `concurrency` group |

## Steps

### 1. Scaffold the repo

Create:

```
meta/
├── README.md          # what this repo manages, how to run it
├── PLAN.md            # this file
├── .gitignore         # .terraform/, *.tfstate*, *.tfvars (secrets), crash logs
├── .tool-versions     # opentofu pinned (mise/asdf)
├── versions.tf        # tofu + provider version constraints
├── backend.tf         # S3 backend → OVH
├── providers.tf       # github provider config
└── repos.tf           # repository definitions (start here; split later)
```

Done when: `tofu fmt -check` and `tofu validate` pass (backend init may be
stubbed with `-backend=false`).

### 2. Configure the OVH S3 backend

OVH S3 is AWS-compatible but not AWS; the backend needs the skip flags and an
endpoint override:

**Partial configuration**: the committed `backend.tf` holds only the state
`key` and OVH's required `skip_*` flags. Bucket, region and endpoint are
identifying and injected at init:

- **Local**: `tofu init -backend-config=backend.hcl` — gitignored, template
  in `backend.example.hcl`.
- **CI**: `-backend-config="..."` flags from the `STATE_BUCKET`,
  `STATE_REGION`, `STATE_ENDPOINT` Actions secrets.

Credentials (never in the repo): `AWS_PROFILE` locally (direnv `.envrc`,
gitignored) → `~/.aws/credentials`; `AWS_ACCESS_KEY_ID` /
`AWS_SECRET_ACCESS_KEY` secrets in CI. No `profile` in `backend.tf` — it
would break on CI runners.

Done when: `tofu init` succeeds and the state object appears in the bucket
after a first `tofu apply` (even with zero resources).

### 3. Configure the GitHub provider

```hcl
provider "github" {
  owner = "foulsystem"
}
```

Auth: PAT via `GITHUB_TOKEN` env var. Scope per D3 (= all): `repo` +
`admin:org`.

Actions' built-in `GITHUB_TOKEN` cannot manage the org (repo-scoped) — the
PAT is stored as the `ORG_ADMIN_TOKEN` secret (secret names cannot start with
`GITHUB_`) and exported as `GITHUB_TOKEN` in the workflow.

Done when: `tofu plan` authenticates and reads the org without error.

### 4. Import existing resources

The org already exists; this repo is itself a repo in it. Nothing gets
recreated — everything existing is imported.

1. Inventory: `gh repo list foulsystem`, `gh api /orgs/foulsystem`, teams,
   members.
2. Write matching resource blocks (`github_repository.meta` first).
3. Import with `import` blocks (plan-reviewable, not CLI one-shots):

   ```hcl
   import {
     to = github_repository.meta
     id = "meta"
   }
   ```

4. `tofu plan` → adjust HCL until the plan is empty (or shows only
   deliberate changes).

Done when: `tofu plan` reports no changes for every imported resource.

### 5. Define the target org state

In order:

1. **Repos** (`repos.tf`): visibility, merge policy, branch protection /
   rulesets, topics. Factor shared settings into a local or module only after
   the third repetition — duplication first, abstraction later.
2. **Teams & members** (`teams.tf`, `members.tf`): `github_membership`,
   `github_team`, `github_team_repository`.
3. **Org settings** (`org.tf`): `github_organization_settings` — default
   repo permission, security defaults.

Done when: the plan is empty against reality and reality was changed only
through this repo for one full iteration.

### 6. CI apply

`.github/workflows/tofu.yml`:

- **PR**: `tofu fmt -check`, `tofu validate`, then `tofu plan` — post the
  plan as a PR comment.
- **Schedule (weekly)**: `tofu plan -detailed-exitcode` — fail on drift, so
  out-of-band UI changes surface as a red run.
- **Push to `main`**: `tofu apply -auto-approve`.
- `concurrency: { group: tofu-state, cancel-in-progress: false }` on both
  jobs — this substitutes for state locking (D5).
- Pin OpenTofu with `opentofu/setup-opentofu` + version from
  `.tool-versions`.
- Secrets: `AWS_ACCESS_KEY_ID`, `AWS_SECRET_ACCESS_KEY` (OVH S3),
  `ORG_ADMIN_TOKEN` (GitHub PAT), `STATE_BUCKET`, `STATE_REGION`,
  `STATE_ENDPOINT` (backend values). Set them before first CI run — manually
  or via `gh secret set`.

Bootstrap order: steps 1–5 run locally (this repo's branch protection and
secrets don't exist yet); once the plan is empty, add the workflow, set
secrets, and all later changes flow through PRs.

Chicken-and-egg: the workflow lives in this repo, which this repo manages —
Tofu manages repo *settings*, never file contents, so `.github/workflows/`
stays out of its drift surface.

Done when: a PR changing a repo description flows plan → review → merge →
apply with no local commands.

### 7. Protect the control plane

Push access to `main` here = org admin (apply is auto-approved). So this repo
guards itself, via its own `github_repository` resource:

- Branch protection / ruleset on `main`: PRs required, the plan job required
  to pass.
- Added in step 5, after CI works — protecting `main` before the workflow
  exists locks you out of bootstrap.

Done when: direct push to `main` is rejected and a PR with a failing plan
cannot merge.

## Reference

### Version pins

- OpenTofu: `>= 1.8`.
- Provider: `integrations/github`, pin `~>` current major (check latest at
  https://registry.opentofu.org/providers/integrations/github).

### Known gotchas

- **No state locking (D5)**: the Actions `concurrency` group serializes CI
  applies; local applies during bootstrap are single-operator. Never run
  locally while CI is applying.
- **Repo deletion**: set `archive_on_destroy = true` on every
  `github_repository` — destroy should archive, never delete.
- **PAT expiry**: an expired token breaks apply silently-until-red. Set a
  calendar reminder at creation; rotation = update `ORG_ADMIN_TOKEN` secret,
  nothing else.
- **State bucket versioning**: verify once that the state bucket has object
  versioning enabled (`aws s3api get-bucket-versioning` against the OVH
  endpoint) — it is the recovery path for a corrupted state.
- **Rate limits**: large orgs hit GitHub API limits on plan; irrelevant now,
  revisit if plan slows.

### Secrets hygiene

Local: PAT in env (`GITHUB_TOKEN`), OVH keys in `~/.aws/credentials` via
`AWS_PROFILE`, backend values in gitignored `backend.hcl`. CI: Actions
secrets (`ORG_ADMIN_TOKEN`, `AWS_ACCESS_KEY_ID`, `AWS_SECRET_ACCESS_KEY`,
`STATE_BUCKET`, `STATE_REGION`, `STATE_ENDPOINT`). `.gitignore` covers
`.envrc`, `backend.hcl`, `*.tfvars`, `*.tfstate*`, `.terraform/`. Nothing
committed here is secret or identifying — it must stay true forever.
