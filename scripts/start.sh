#!/usr/bin/env bash
# Bring up the whole stack: ordered `tofu apply` over every component in infra/.
# Components are numbered (10-network, 20-cluster, ...) so lexical order IS apply order.
# Idempotent: re-running converges an already-live stack instead of failing.
set -euo pipefail

repo_root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"

# shellcheck source=lib/dash0-switches.sh source-path=SCRIPTDIR
source "${repo_root}/scripts/lib/dash0-switches.sh"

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
