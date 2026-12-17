resource "github_membership" "spnngl" {
  username = "spnngl"
  role     = "admin"
}

import {
  to = github_membership.spnngl
  id = "foulsystem:spnngl"
}
