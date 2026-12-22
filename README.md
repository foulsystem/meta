# meta

[![OpenSSF Scorecard](https://api.scorecard.dev/projects/github.com/foulsystem/meta/badge)](https://scorecard.dev/viewer/?uri=github.com/foulsystem/meta)

Infrastructure-as-code for the [`foulsystem`](https://github.com/foulsystem)
GitHub organization: repos, teams, members, org settings. OpenTofu +
[`integrations/github`](https://registry.opentofu.org/providers/integrations/github)
provider; state in an OVHcloud S3 bucket (values in gitignored `backend.hcl`,
see `backend.example.hcl`).

## Running locally (bootstrap only)

Changes normally flow through PRs — CI plans on PR and applies on `main`.

```sh
cp backend.example.hcl backend.hcl   # fill in bucket/region/endpoint
export AWS_PROFILE=<ovh-s3-profile>  # OVH S3 creds from ~/.aws/credentials
export GITHUB_TOKEN=<PAT>            # scopes: repo + admin:org
tofu init -backend-config=backend.hcl
tofu plan
```
