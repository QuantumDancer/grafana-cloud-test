# Optional second observability backend (spec #4). The Dash0-specific parts of this component:
#   - this file: the switches, the 35-dash0 remote-state read, the Alloy destination and routes
#   - dash0-operator.tf: the optional operator (its own header)
#   - k8s-monitoring.tf: the `local.dash0_*` references (destinations, routes)
#   - envoy-gateway.tf: the variant hostname in the Certificate's dnsNames
#   - locals.tf and outputs.tf: `dash0_shop_hostname`, read by scripts/deploy-shop.sh
# `grep -i dash0 infra/40-platform` lists them all.
# Off by default: with `dash0_enabled = false` no Dash0 state is read, no destination is declared,
# and the rendered Alloy config is the one this component produced before Dash0 existed.

variable "dash0_enabled" {
  description = <<-EOT
    Also send every signal Alloy collects to Dash0. scripts/start.sh and stop.sh set this from
    DASH0_ENABLED (via TF_VAR_dash0_enabled) and apply/destroy 35-dash0 under the same switch.
  EOT
  type        = bool
  default     = false
}

# The per-signal switches below only matter when dash0_enabled is true. They are per
# destination, not per source: `dash0_logs_enabled = false` drops the Shop backend's OTLP logs
# too, not just scraped pod logs.
variable "dash0_metrics_enabled" {
  description = "Send metrics to Dash0 (when dash0_enabled)."
  type        = bool
  default     = true
}

variable "dash0_logs_enabled" {
  description = "Send logs to Dash0 (when dash0_enabled)."
  type        = bool
  default     = true
}

variable "dash0_traces_enabled" {
  description = "Send traces to Dash0 (when dash0_enabled)."
  type        = bool
  default     = true
}

# Only evaluated (and the statefile only required) when Dash0 is on. CONTRACT with 35-dash0:
#   otlp_grpc_endpoint, dataset - Alloy destination URL (with scheme/port) and dataset slug
#   ingest_token (sensitive)    - dataset-scoped bearer token
#   frontend_hostname           - hostname of the Dash0 frontend variant
data "terraform_remote_state" "dash0" {
  count   = var.dash0_enabled ? 1 : 0
  backend = "local"
  config = {
    path = "${path.module}/../35-dash0/terraform.tfstate"
  }
}

locals {
  dash0 = var.dash0_enabled ? data.terraform_remote_state.dash0[0].outputs : null

  # Merged into the chart's `destinations` map.
  dash0_destinations = var.dash0_enabled ? {
    dash0 = {
      type     = "otlp"
      url      = local.dash0.otlp_grpc_endpoint
      protocol = "grpc"
      auth = {
        type        = "bearerToken"
        bearerToken = local.dash0.ingest_token
      }
      extraHeaders = {
        "Dash0-Dataset" = local.dash0.dataset
      }
      metrics = { enabled = var.dash0_metrics_enabled }
      logs    = { enabled = var.dash0_logs_enabled }
      traces  = { enabled = var.dash0_traces_enabled }
      processors = {
        resourceAttributes = {
          # The chart's default remove list deletes k8s.pod.uid, which Dash0 keys its
          # Kubernetes views on. Per destination: Grafana Cloud's OTLP destination keeps
          # stripping it.
          useDefaultRemoveList = false
        }
      }
    }
  } : {}

  # The chart sends Prometheus- and Loki-native sources (cluster metrics, cost metrics, cluster
  # events, pod logs, the PostgreSQL integration) only to destinations of their own type unless
  # a feature lists its destinations explicitly; an OTLP destination is then ignored. An
  # explicit list replaces that choice, so each one must name the Grafana Cloud destination too.
  # With Dash0 off these collapse to exactly what the chart picked on its own.
  dash0_destination_names = var.dash0_enabled ? ["dash0"] : []

  dash0_routes = {
    metrics          = concat(["grafanaCloudPrometheus"], local.dash0_destination_names)
    logs             = concat(["grafanaCloudLoki"], local.dash0_destination_names)
    metrics_and_logs = concat(["grafanaCloudPrometheus", "grafanaCloudLoki"], local.dash0_destination_names)
  }
}
