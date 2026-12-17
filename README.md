# meta

Infrastructure-as-code for the [`foulsystem`](https://github.com/foulsystem)
GitHub organization: repos, teams, members, org settings. OpenTofu +
[`integrations/github`](https://registry.opentofu.org/providers/integrations/github)
provider; state in an OVHcloud S3 bucket (values in gitignored `backend.hcl`,
see `backend.example.hcl`).

See [PLAN.md](PLAN.md) for the build plan and all decisions.

## Running locally (bootstrap only)

Changes normally flow through PRs — CI plans and applies (see PLAN.md step 6).

```sh
cp backend.example.hcl backend.hcl   # fill in bucket/region/endpoint
export AWS_PROFILE=<ovh-s3-profile>  # OVH S3 creds from ~/.aws/credentials
export GITHUB_TOKEN=<PAT>            # scopes: repo + admin:org
tofu init -backend-config=backend.hcl
tofu plan
```
