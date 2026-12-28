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
  repository  = github_repository.this["foulwaf"].name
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

    # Not strict (see dot_github_main).
    required_status_checks {
      required_check {
        context        = "required"
        integration_id = 15368 # GitHub Actions
      }
      required_check {
        context        = "careful"
        integration_id = 15368 # GitHub Actions
      }
      required_check {
        context        = "mutants"
        integration_id = 15368 # GitHub Actions
      }
    }
  }
}

# Control-plane protection: push access to main = org admin, so main
# only moves through a PR with a green tofu run.
resource "github_repository_ruleset" "meta_main" {
  name        = "main"
  repository  = github_repository.this["meta"].name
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

    # Solo org: PR required, approvals not (cannot approve own PR).
    pull_request {
      required_approving_review_count = 0
      allowed_merge_methods           = ["rebase"]
    }

    # The jobs that run on every pull request. Not lint-workflows,
    # security-insights or renovate-config: path-filtered, they don't
    # report on every pull request, and a required check that never
    # reports blocks the merge. Not strict (see dot_github_main).
    required_status_checks {
      required_check {
        context        = "tofu"
        integration_id = 15368 # GitHub Actions
      }
      required_check {
        context        = "commit-check / Commit Check"
        integration_id = 15368 # GitHub Actions
      }
      required_check {
        context        = "betterleaks / Secret Scanning"
        integration_id = 15368 # GitHub Actions
      }
      required_check {
        context        = "trivy-fs / Trivy"
        integration_id = 15368 # GitHub Actions
      }
      required_check {
        context        = "dependency-review / Dependency Review"
        integration_id = 15368 # GitHub Actions
      }
    }

    # The tools that upload on every pull request, as foulwaf's
    # quality-gates ruleset requires them. Not poutine: it uploads only
    # when lint-workflows runs (path-filtered), and a required tool
    # without results for the pull request's commit blocks the merge.
    required_code_scanning {
      required_code_scanning_tool {
        tool                      = "CodeQL"
        alerts_threshold          = "errors"
        security_alerts_threshold = "high_or_higher"
      }
      required_code_scanning_tool {
        tool                      = "betterleaks"
        alerts_threshold          = "errors"
        security_alerts_threshold = "high_or_higher"
      }
      required_code_scanning_tool {
        tool                      = "Trivy"
        alerts_threshold          = "errors"
        security_alerts_threshold = "high_or_higher"
      }
    }
  }
}

# CI trust root: every org repo calls .github's reusable workflows at
# @main, so whatever lands there runs in all of them. No bypass, admins
# included; break-glass is a meta PR setting enforcement = "disabled".
resource "github_repository_ruleset" "dot_github_main" {
  name        = "main"
  repository  = github_repository.this[".github"].name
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

    # ci.yml's Required job, which needs every other CI job: a new job
    # needs no change here, and matrix job names can't be listed.
    # Not strict: a PR needn't be rebased on the latest main to merge, so
    # automerged PRs don't queue behind each other's rebases. A semantic
    # conflict between two PRs shows on main's push run instead.
    required_status_checks {
      required_check {
        context        = "Required"
        integration_id = 15368 # GitHub Actions
      }
    }
  }
}

# speculaire main protection, half of the picture as foulwaf's: its
# code_quality rule lives in a hand-managed "quality-gates" ruleset on the
# repo. The repository itself isn't managed here yet, hence its name as a
# string.
resource "github_repository_ruleset" "speculaire_main" {
  name        = "main"
  repository  = "speculaire"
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

    # Solo org: PR required, approvals not (cannot approve own PR).
    pull_request {
      required_approving_review_count = 0
      allowed_merge_methods           = ["rebase"]
    }

    # `required` is ci.yml's job that needs every other one. Not strict
    # (see dot_github_main).
    required_status_checks {
      required_check {
        context        = "required"
        integration_id = 15368 # GitHub Actions
      }
      required_check {
        context        = "commit-check / Commit Check"
        integration_id = 15368 # GitHub Actions
      }
      required_check {
        context        = "betterleaks / Secret Scanning"
        integration_id = 15368 # GitHub Actions
      }
      required_check {
        context        = "dependency-review / Dependency Review"
        integration_id = 15368 # GitHub Actions
      }
    }
  }
}

# fok main protection. A change to its kernel rebuilds it, and `required`
# then takes one to two hours to report.
resource "github_repository_ruleset" "fok_main" {
  name        = "main"
  repository  = github_repository.this["fok"].name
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

    # Solo org: PR required, approvals not (cannot approve own PR).
    pull_request {
      required_approving_review_count = 0
      allowed_merge_methods           = ["rebase"]
    }

    # `required` is ci.yml's job that needs every other one, the arm64
    # builds included. Not strict (see dot_github_main).
    required_status_checks {
      required_check {
        context        = "required"
        integration_id = 15368 # GitHub Actions
      }
      required_check {
        context        = "commit-check / Commit Check"
        integration_id = 15368 # GitHub Actions
      }
      required_check {
        context        = "betterleaks / Secret Scanning"
        integration_id = 15368 # GitHub Actions
      }
      required_check {
        context        = "dependency-review / Dependency Review"
        integration_id = 15368 # GitHub Actions
      }
    }
  }
}

# fi main protection. `required` includes the coverage upload, which fails
# unless GitHub Code Quality is enabled on the repository: done by hand,
# through the API (repos/foulsystem/fi/code-quality/setup).
resource "github_repository_ruleset" "fi_main" {
  name        = "main"
  repository  = github_repository.this["fi"].name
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

    # Solo org: PR required, approvals not (cannot approve own PR).
    pull_request {
      required_approving_review_count = 0
      allowed_merge_methods           = ["rebase"]
    }

    # The same as foulwaf's. Not strict (see dot_github_main).
    required_status_checks {
      required_check {
        context        = "required"
        integration_id = 15368 # GitHub Actions
      }
      required_check {
        context        = "careful"
        integration_id = 15368 # GitHub Actions
      }
      required_check {
        context        = "mutants"
        integration_id = 15368 # GitHub Actions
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
    github_repository.this[".github"].name,
    github_repository.this["foulwaf"].name,
    "speculaire", # not managed here yet (see speculaire_main)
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
