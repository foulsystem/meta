# Auth: GITHUB_TOKEN env var (PAT, scopes: repo + admin:org).
# In CI the PAT comes from the ORG_ADMIN_TOKEN secret.
provider "github" {
  owner = "foulsystem"
}
