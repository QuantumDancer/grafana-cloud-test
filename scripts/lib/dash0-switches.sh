# shellcheck shell=bash
# Sourced by start.sh, stop.sh and deploy-shop.sh (not executable on its own): validates the
# Dash0 switches once and exports them to tofu as TF_VAR_dash0_enabled and
# TF_VAR_dash0_operator_enabled. Both are off by default; unset means false.

# DASH0: optional second observability backend (spec #4). When on, the 35-dash0 component is
# applied/destroyed with the rest, and 40-platform adds a Dash0 destination. When off, no Dash0
# credentials are needed.
case "${DASH0_ENABLED:-false}" in
  true) export TF_VAR_dash0_enabled=true ;;
  false) export TF_VAR_dash0_enabled=false ;;
  *)
    echo "ERROR: DASH0_ENABLED must be 'true' or 'false' (got '${DASH0_ENABLED}')." >&2
    exit 1
    ;;
esac

# DASH0_OPERATOR: session-only Dash0 operator beside Alloy (ticket #10). Only meaningful
# together with DASH0_ENABLED=true; it takes pod logs, Kubernetes metrics and events away from
# Alloy's Dash0 path.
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
