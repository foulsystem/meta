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

import {
  to = github_repository_ruleset.foulwaf_main
  id = "foulwaf:29684382"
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
