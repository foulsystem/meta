# Copy to backend.hcl (gitignored) and fill in; then: tofu init -backend-config=backend.hcl
bucket = "<state-bucket>"
region = "<region>"
endpoints = {
  s3 = "https://s3.<region>.io.cloud.ovh.net/"
}
