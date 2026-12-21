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

# Public (dash0_pk_) token for the Dash0 frontend variant's Web SDK (#7). It ships in the page's
# runtime config, which is why Dash0 fixes its scope to browser data; allowedDomains narrows it
# to the variant's host. `spec.kind: public` is not in the provider docs but is passed through
# verbatim (minted live: the token starts `dash0_pk_`). Skipped when `dash0_web_sdk_token`
# supplies one by hand.
#
# The API echoes the fixed scope back (`spec.actions`, `scope.signals`), and the provider diffs
# the YAML against that echo, so both are spelled out exactly as returned. Leaving them out made
# every plan show an in-place update. Dash0 rejects any other scope on a public token, so this
# is not a knob. The API also returns `metadata.labels` and `annotations` that are not set here.
# TODO: confirm live that the plan is now empty; if labels/annotations still drift, copy the
# returned values in, or fall back to `lifecycle { ignore_changes = [auth_token_yaml] }`.
resource "dash0_auth_token" "web_sdk" {
  count = var.dash0_web_sdk_token == "" ? 1 : 0

  auth_token_yaml = <<-YAML
    apiVersion: dash0.com/v1alpha1
    kind: Dash0AuthToken
    metadata:
      name: spyglass session Web SDK (${var.dash0_frontend_hostname})
    spec:
      kind: public
      allowedDomains:
        - ${var.dash0_frontend_hostname}
      actions:
        - ingest:logs
        - ingest:spans
        - ingest:profiles
      scope:
        datasets:
          restriction: restricted
          slugs:
            - ${var.dash0_dataset}
        signals:
          restriction: restricted
          types:
            - webEvents
            - sessionReplays
            - profiles
            - spans
            - logs
      ingestion:
        defaultDataset: ${var.dash0_dataset}
  YAML
}
