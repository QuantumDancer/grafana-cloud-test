# Component 35: per-session resources inside the user's existing, long-lived Dash0 org.
# Optional: scripts/start.sh and scripts/stop.sh skip it unless DASH0_ENABLED=true, and
# 40-platform only reads its outputs in that case.
#
# Like 30-grafana-cloud (ADR-0003), this never creates or destroys the long-lived parts: the
# `spyglass` dataset and the bootstrap admin token are made once by hand in the Dash0 UI so
# Dash0 keeps its history across sessions. Only what a session needs (an ingest token) lives here.
#
# Dash0 is a time-boxed experiment (spec #4). To remove it later: delete this directory, the
# `dash0.tf` file in 40-platform and its references (grep -i dash0), and the DASH0_ENABLED
# blocks in scripts/.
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
