variable "billing_email" {
  description = "Org billing email. Identifying — supplied via TF_VAR_billing_email (BILLING_EMAIL secret in CI, .envrc locally)."
  type        = string
  sensitive   = true
}
