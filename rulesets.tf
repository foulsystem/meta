# foulwaf main protection — deliberately HALF of the picture:
#
# foulwaf's quality gates (code_quality, code_coverage, code_scanning with
# CodeQL + betterleaks) live in a separate, hand-managed "quality-gates"
# ruleset on the repo, NOT here. The integrations/github provider (v6.13)
# has no schema for code_quality/code_coverage: importing them would make
# the first apply rewrite the ruleset with only the rules the provider
# knows and silently wipe those gates. Rulesets compose (most restrictive
# wins), so splitting loses no enforcement.
#
# When the provider learns those rules, fold quality-gates into this one.
resource "github_repository_ruleset" "foulwaf_main" {
  name        = "main"
  repository  = github_repository.foulwaf.name
  target      = "branch"
  enforcement = "active"

  conditions {
    ref_name {
      include = ["~DEFAULT_BRANCH"]
      exclude = []
    }
  }

  rules {
    deletion                = true
    non_fast_forward        = true
    required_linear_history = true

    pull_request {
      required_approving_review_count = 0
      allowed_merge_methods           = ["rebase"]
    }

    required_status_checks {
      strict_required_status_checks_policy = true
      required_check {
        context        = "required"
        integration_id = 15368 # GitHub Actions
      }
    }
  }
}

# Control-plane protection: push access to main = org admin, so main
# only moves through a PR with a green tofu run.
resource "github_repository_ruleset" "meta_main" {
  name        = "protect-main"
  repository  = github_repository.meta.name
  target      = "branch"
  enforcement = "active"

  conditions {
    ref_name {
      include = ["~DEFAULT_BRANCH"]
      exclude = []
    }
  }

  rules {
    deletion         = true
    non_fast_forward = true

    # Solo org: PR required, approvals not (cannot approve own PR).
    pull_request {
      required_approving_review_count = 0
    }

    required_status_checks {
      required_check {
        context = "tofu"
      }
    }
  }
}

# CI trust root: every org repo calls .github's reusable workflows at
# @main, so whatever lands there runs in all of them. No bypass, admins
# included; break-glass is a meta PR setting enforcement = "disabled".
resource "github_repository_ruleset" "dot_github_main" {
  name        = "main"
  repository  = github_repository.dot_github.name
  target      = "branch"
  enforcement = "active"

  conditions {
    ref_name {
      include = ["~DEFAULT_BRANCH"]
      exclude = []
    }
  }

  rules {
    deletion                = true
    non_fast_forward        = true
    required_linear_history = true

    # Solo org: PR required, approvals and code owner review not (cannot
    # approve own PR).
    pull_request {
      required_approving_review_count = 0
      allowed_merge_methods           = ["rebase"]
    }

    # The CI jobs that run on every PR. Not required: the image scan
    # matrix (skipped without images, name varies with them).
    # Strict: main must be green as merged, not just as branched;
    # Renovate rebases its automerge PRs when they fall behind.
    required_status_checks {
      strict_required_status_checks_policy = true

      dynamic "required_check" {
        for_each = [
          "Composite actions",
          "betterleaks / Secret Scanning",
          "commit-check / Commit Check",
          "dependency-review / Dependency Review",
          "lint / Lint workflows",
          "renovate-config / Validate Renovate config",
          "trivy-fs / Trivy",
          "trivy-image-scan / Find images",
        ]
        content {
          context        = required_check.value
          integration_id = 15368 # GitHub Actions
        }
      }
    }
  }
}

# Release tags: release-rust.yml and build-image.yml publish on a `v*`
# tag push, so creating one is a release. Org rulesets need GitHub Team
# (org is on Free), hence one ruleset per releasing repo. Two rulesets
# because a bypass covers every rule of its ruleset: admins may create
# a release tag, nobody may move or delete one.
locals {
  release_repos = toset([
    github_repository.dot_github.name,
    github_repository.foulwaf.name,
  ])
}

resource "github_repository_ruleset" "release_tags_create" {
  for_each = local.release_repos

  name        = "release-tags-create"
  repository  = each.value
  target      = "tag"
  enforcement = "active"

  conditions {
    ref_name {
      include = ["refs/tags/v*"]
      exclude = []
    }
  }

  rules {
    creation = true
  }

  bypass_actors {
    actor_type  = "RepositoryRole"
    actor_id    = 5 # admin
    bypass_mode = "always"
  }
}

resource "github_repository_ruleset" "release_tags_immutable" {
  for_each = local.release_repos

  name        = "release-tags-immutable"
  repository  = each.value
  target      = "tag"
  enforcement = "active"

  conditions {
    ref_name {
      include = ["refs/tags/v*"]
      exclude = []
    }
  }

  rules {
    update   = true
    deletion = true
  }
}
