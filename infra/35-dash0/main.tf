# Env vars beat provider attributes: DASH0_API_URL / DASH0_AUTH_TOKEN / DASH0_DATASET exported
# in the shell (e.g. for the dash0 CLI) silently override the values below.
provider "dash0" {
  url        = var.dash0_api_url
  auth_token = var.dash0_auth_token
  dataset    = var.dash0_dataset
}

# Ingest token for Alloy's Dash0 destination. Scoped to the one dataset; the destination also
# sends a `Dash0-Dataset` header. Dash0 rejects (and loses) data naming a dataset the token may
# not write to, so a typo in either place fails loudly instead of landing in the wrong dataset.
# The secret is only returned on create and lands in the (local, untracked, ADR-0001) state.
resource "dash0_auth_token" "ingest" {
  auth_token_yaml = <<-YAML
    apiVersion: dash0.com/v1alpha1
    kind: Dash0AuthToken
    metadata:
      name: spyglass session ingest (Alloy)
    spec:
      actions:
        - ingest:logs
        - ingest:metrics
        - ingest:spans
      scope:
        datasets:
          restriction: restricted
          slugs:
            - ${var.dash0_dataset}
      ingestion:
        defaultDataset: ${var.dash0_dataset}
  YAML
}
