terraform {
  # Partial configuration: bucket, region and endpoint are identifying and
  # supplied at init time, never committed.
  #   Local: tofu init -backend-config=backend.hcl   (gitignored; see
  #          backend.example.hcl)
  #   CI:    -backend-config="..." flags from Actions secrets.
  # See: https://opentofu.org/docs/language/settings/backends/configuration/#partial-configuration
  backend "s3" {
    key = "foulsystem/meta.tfstate"

    skip_credentials_validation = true
    skip_region_validation      = true
    skip_requesting_account_id  = true
    skip_s3_checksum            = true

    # Credentials: AWS_PROFILE locally (~/.aws/credentials),
    # AWS_ACCESS_KEY_ID / AWS_SECRET_ACCESS_KEY secrets in CI.
  }
}
