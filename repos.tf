# Shared repo conventions: rebase-only merges, clean branches.
# Factor into a module only after the third repetition.
#
# Org-wide, hand-managed until integrations/github (v6.13) can express
# them (integrations/terraform-provider-github#2746, #3228, #3542):
# - immutable releases, enforced on all repositories
#   (orgs/foulsystem/settings/immutable-releases);
# - code security configuration "foulsystem" (id 313802), enforced,
#   attached to all repositories and the default for new ones: private
#   vulnerability reporting, dependency graph, Dependabot alerts, secret
#   scanning with push protection, CodeQL default setup. Not GitHub's
#   "GitHub recommended": GitHub changes it, and it isn't enforced.

resource "github_repository" "meta" {
  name        = "meta"
  description = ""
  # Public so the free plan enforces the main ruleset; nothing committed
  # here is secret or identifying — keep it that way.
  visibility = "public"

  has_issues   = true
  has_wiki     = false
  has_projects = false

  allow_merge_commit     = false
  allow_squash_merge     = false
  allow_rebase_merge     = true
  allow_update_branch    = true
  delete_branch_on_merge = true

  # Destroy must archive, never delete.
  archive_on_destroy = true
}

# Org-wide defaults: community health files + the org profile.
# https://docs.github.com/en/repositories/managing-your-repositorys-settings-and-features/customizing-your-repository/about-dot-github-directories-and-repositories#the-github-repository
resource "github_repository" "dot_github" {
  name        = ".github"
  description = "Org-wide community health files and profile"
  # Must be public: the org profile and default health files only work
  # from a public .github repo.
  visibility = "public"

  has_issues   = true
  has_wiki     = false
  has_projects = false

  allow_merge_commit     = false
  allow_squash_merge     = false
  allow_rebase_merge     = true
  allow_auto_merge       = true
  allow_update_branch    = true
  delete_branch_on_merge = true

  # Content is managed by hand, only the repo itself is managed here.
  archive_on_destroy = true
}

resource "github_repository" "foulwaf" {
  name        = "foulwaf"
  description = ""
  visibility  = "public"

  has_issues   = true
  has_wiki     = true
  has_projects = true

  allow_merge_commit     = false
  allow_squash_merge     = false
  allow_rebase_merge     = true
  allow_auto_merge       = true
  allow_update_branch    = true
  delete_branch_on_merge = true

  archive_on_destroy = true
}
