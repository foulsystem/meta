resource "github_organization_settings" "this" {
  billing_email = var.billing_email
  location      = "France"

  default_repository_permission           = "read"
  members_can_create_repositories         = true
  members_can_create_public_repositories  = true
  members_can_create_private_repositories = true
  has_organization_projects               = true
  has_repository_projects                 = true
}

import {
  to = github_organization_settings.this
  id = "foulsystem"
}
