#!/bin/sh
# Generates the runtime config the built bundle reads at startup (see
# src/config.ts) from environment variables. Installed as
# /docker-entrypoint.d/50-spyglass-config.sh, one of the hook scripts the
# nginxinc/nginx-unprivileged base image's own entrypoint runs (in filename
# order) *before* it execs nginx itself — so this script must not exec or
# background anything, just write the file and return. Written in POSIX sh,
# not bash, because the alpine base only ships /bin/sh.
set -eu

CONFIG_PATH="/usr/share/nginx/html/config.js"
BROWSER_SDK="${BROWSER_SDK:-faro}"
FARO_COLLECTOR_URL="${FARO_COLLECTOR_URL:-}"
FARO_APP_KEY="${FARO_APP_KEY:-}"
DASH0_ENDPOINT="${DASH0_ENDPOINT:-}"
DASH0_AUTH_TOKEN="${DASH0_AUTH_TOKEN:-}"
DASH0_DATASET="${DASH0_DATASET:-}"
APP_ENVIRONMENT="${APP_ENVIRONMENT:-test}"
FAULTS_ENABLED="${FAULTS_ENABLED:-true}"

# Hand-rolled JSON string escaping (backslash and double-quote only) rather
# than reaching for jq/envsubst: keeps the image's runtime dependency surface
# to "nginx and sh", and the only untrusted-ish input here is operator-set
# env vars, not user data.
escape_json() {
  printf '%s' "$1" | sed 's/\\/\\\\/g; s/"/\\"/g'
}

# An unknown value must stop the container: a typo silently falling back to
# Faro would hide a misconfigured frontend variant.
case "$BROWSER_SDK" in
  faro | dash0) ;;
  *)
    echo "50-spyglass-config.sh: unknown BROWSER_SDK '$BROWSER_SDK' (expected faro or dash0)" >&2
    exit 1
    ;;
esac

collector_url_escaped=$(escape_json "$FARO_COLLECTOR_URL")
app_key_escaped=$(escape_json "$FARO_APP_KEY")
dash0_endpoint_escaped=$(escape_json "$DASH0_ENDPOINT")
dash0_token_escaped=$(escape_json "$DASH0_AUTH_TOKEN")
dash0_dataset_escaped=$(escape_json "$DASH0_DATASET")
environment_escaped=$(escape_json "$APP_ENVIRONMENT")

# FAULTS_ENABLED is a boolean flag, not free text, so it's written as a bare
# JS literal rather than a quoted+escaped string like the others.
case "$FAULTS_ENABLED" in
  true | True | TRUE | 1) faults_enabled_literal=true ;;
  *) faults_enabled_literal=false ;;
esac

cat > "$CONFIG_PATH" <<EOF
window.__SPYGLASS_CONFIG__ = {
  browserSdk: "${BROWSER_SDK}",
  faroCollectorUrl: "${collector_url_escaped}",
  faroAppKey: "${app_key_escaped}",
  dash0Endpoint: "${dash0_endpoint_escaped}",
  dash0AuthToken: "${dash0_token_escaped}",
  dash0Dataset: "${dash0_dataset_escaped}",
  appEnvironment: "${environment_escaped}",
  faultsEnabled: ${faults_enabled_literal}
};
EOF
