# Shared repo conventions: rebase-only merges, clean branches.
# Factor into a module only after the third repetition.

resource "github_repository" "meta" {
  name        = "meta"
  description = ""
  # Public so the free plan enforces the main ruleset; nothing committed
  # here is secret or identifying — keep it that way.
  visibility = "public"

  has_issues   = false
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
  allow_update_branch    = true
  delete_branch_on_merge = true

  # Creates main so github_repository_file has a branch to write to.
  auto_init          = true
  archive_on_destroy = true
}

# Shown on https://github.com/foulsystem
resource "github_repository_file" "org_profile_readme" {
  repository          = github_repository.dot_github.name
  branch              = "main"
  file                = "profile/README.md"
  commit_message      = "docs: org profile"
  overwrite_on_create = true

  content = <<-EOT
    # foulsystem

    Everything here is managed as code from the
    [meta](https://github.com/foulsystem/meta) repository.
  EOT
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
