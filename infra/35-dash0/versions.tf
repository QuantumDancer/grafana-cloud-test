# Component 35: per-session resources inside the user's existing, long-lived Dash0 org.
# Optional: scripts/start.sh and scripts/stop.sh skip it unless DASH0_ENABLED=true, and
# 40-platform only reads its outputs in that case.
#
# Like 30-grafana-cloud (ADR-0003), this never creates or destroys the long-lived parts: the
# `spyglass` dataset and the bootstrap admin token are made once by hand in the Dash0 UI so
# Dash0 keeps its history across sessions. Only what a session needs lives here: the ingest
# token, the Web SDK's public token and the synthetic check.
#
# Dash0 is a time-boxed experiment (spec #4). To remove it later, delete or revert every
# Dash0 touchpoint (`grep -rli dash0` finds them; the list is the contract):
#   - infra/35-dash0 (this directory)
#   - infra/40-platform: dash0.tf, dash0-operator.tf, and the dash0 references in
#     k8s-monitoring.tf, envoy-gateway.tf, locals.tf, outputs.tf
#   - charts/shop: templates/dash0-*.yaml and the `dash0Frontend` values
#   - apps/frontend: src/dash0.ts and its browser-SDK selection (config.ts, telemetry.ts),
#     the DASH0_* entries in docker/docker-entrypoint.sh and public/config.js, @dash0/sdk-web
#   - scripts: lib/dash0-switches.sh and the Dash0 blocks in start.sh, stop.sh, deploy-shop.sh
#   - docs: docs/comparison/, the Dash0 notes in README.md and ADR-0004's addendum
terraform {
  required_version = ">= 1.8"

  required_providers {
    dash0 = {
      source = "dash0hq/dash0"
      # Exact pin: the provider ships several times a week. 1.29.0 is the floor (older
      # releases reject the `dash0_sk_` tokens the UI issues today); 1.31.0 was current on
      # 2026-12-21.
      version = "1.31.0"
    }
  }

  backend "local" {}
}
