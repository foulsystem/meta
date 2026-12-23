# Hand-managed org settings (no GitHub API, so no provider support — do
# not look for them here):
# - Packages → "Package creation: Public" (allows publishing public
#   packages): https://github.com/organizations/foulsystem/settings/packages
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
