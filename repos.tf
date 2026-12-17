# Shared repo conventions: rebase-only merges, clean branches.
# Factor into a module only after the third repetition.

resource "github_repository" "meta" {
  name        = "meta"
  description = ""
  # Public so the free plan enforces the main ruleset (PLAN.md step 7);
  # nothing committed here is secret or identifying — keep it that way.
  visibility = "public"

  has_issues   = true
  has_wiki     = false
  has_projects = true

  allow_merge_commit     = false
  allow_squash_merge     = false
  allow_rebase_merge     = true
  allow_update_branch    = true
  delete_branch_on_merge = true

  # Destroy must archive, never delete.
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

import {
  to = github_repository.meta
  id = "meta"
}

import {
  to = github_repository.foulwaf
  id = "foulwaf"
}
