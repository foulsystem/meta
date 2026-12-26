# Shared repo conventions: rebase-only merges, clean branches. One resource
# for every repository; `local.repositories` holds what differs.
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

locals {
  # Keyed by repository name. speculaire isn't managed here yet (see
  # speculaire_main).
  repositories = {
    # Nothing committed here is secret or identifying — keep it that way.
    meta = {
      description      = ""
      has_wiki         = false
      has_projects     = false
      allow_auto_merge = false
    }
    # Org-wide defaults: community health files + the org profile, which
    # only work from a public .github repo. Content is managed by hand.
    # https://docs.github.com/en/repositories/managing-your-repositorys-settings-and-features/customizing-your-repository/about-dot-github-directories-and-repositories#the-github-repository
    ".github" = {
      description      = "Org-wide community health files and profile"
      has_wiki         = false
      has_projects     = false
      allow_auto_merge = true
    }
    foulwaf = {
      description      = ""
      has_wiki         = true
      has_projects     = true
      allow_auto_merge = true
    }
    fok = {
      description      = "A minimal NixOS-based distribution for Kubernetes nodes"
      has_wiki         = false
      has_projects     = false
      allow_auto_merge = true
    }
  }
}

resource "github_repository" "this" {
  for_each = local.repositories

  name        = each.key
  description = each.value.description
  # Public so the free plan enforces the main rulesets.
  visibility = "public"

  has_issues   = true
  has_wiki     = each.value.has_wiki
  has_projects = each.value.has_projects

  allow_merge_commit     = false
  allow_squash_merge     = false
  allow_rebase_merge     = true
  allow_auto_merge       = each.value.allow_auto_merge
  allow_update_branch    = true
  delete_branch_on_merge = true

  # Destroy must archive, never delete.
  archive_on_destroy = true
}

# The three resources this one replaces. Drop once applied.
moved {
  from = github_repository.meta
  to   = github_repository.this["meta"]
}

moved {
  from = github_repository.dot_github
  to   = github_repository.this[".github"]
}

moved {
  from = github_repository.foulwaf
  to   = github_repository.this["foulwaf"]
}

# fok existed before it was managed here. Drop once applied.
import {
  to = github_repository.this["fok"]
  id = "fok"
}
