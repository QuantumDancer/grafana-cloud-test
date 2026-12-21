#!/usr/bin/env bash
# Bring up the whole stack: ordered `tofu apply` over every component in infra/.
# Components are numbered (10-network, 20-cluster, ...) so lexical order IS apply order.
# Idempotent: re-running converges an already-live stack instead of failing.
set -euo pipefail

repo_root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"

# DASH0: optional second observability backend (spec #4), off by default. When on, the
# 35-dash0 component is applied/destroyed with the rest, and 40-platform (told through
# TF_VAR_dash0_enabled) adds a Dash0 destination. When off, no Dash0 credentials are needed.
case "${DASH0_ENABLED:-false}" in
  true) export TF_VAR_dash0_enabled=true ;;
  false) export TF_VAR_dash0_enabled=false ;;
  *)
    echo "ERROR: DASH0_ENABLED must be 'true' or 'false' (got '${DASH0_ENABLED}')." >&2
    exit 1
    ;;
esac

# DASH0_OPERATOR: session-only Dash0 operator beside Alloy (ticket #10), off by default. Only
# meaningful together with DASH0_ENABLED=true; it takes pod logs, Kubernetes metrics and events
# away from Alloy's Dash0 path.
case "${DASH0_OPERATOR_ENABLED:-false}" in
  true)
    if [[ "$TF_VAR_dash0_enabled" != "true" ]]; then
      echo "ERROR: DASH0_OPERATOR_ENABLED=true needs DASH0_ENABLED=true." >&2
      exit 1
    fi
    export TF_VAR_dash0_operator_enabled=true
    ;;
  false) export TF_VAR_dash0_operator_enabled=false ;;
  *)
    echo "ERROR: DASH0_OPERATOR_ENABLED must be 'true' or 'false' (got '${DASH0_OPERATOR_ENABLED}')." >&2
    exit 1
    ;;
esac

for component in "$repo_root"/infra/*/; do
  name="$(basename "$component")"
  # DASH0: skip the optional component unless the switch is on.
  if [[ "$name" == "35-dash0" && "$TF_VAR_dash0_enabled" != "true" ]]; then
    echo "==> skip ${name} (DASH0_ENABLED is not true)"
    continue
  fi
  echo "==> apply ${name}"
  # `init` is idempotent and cheap once providers are cached; running it every time
  # means a fresh clone (or a new component) never needs a manual init step.
  tofu -chdir="$component" init -input=false
  tofu -chdir="$component" apply -input=false -auto-approve
done

echo
echo "Cluster access:"
tofu -chdir="$repo_root/infra/20-cluster" output -raw kubeconfig_command
echo
