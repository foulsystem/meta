# Control-plane protection (PLAN.md step 7): push access to main = org
# admin, so main only moves through a PR with a green tofu run.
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
