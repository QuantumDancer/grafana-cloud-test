# Session-only Dash0 Kubernetes operator beside Alloy (spec #4, ticket #10). Everything
# operator-specific lives in this file, plus the three `local.dash0_alloy_routes` references in
# k8s-monitoring.tf. Delete this file and point those references back at
# `local.dash0_routes` (dash0.tf) to remove the feature.
#
# Off by default and meaningful only with `dash0_enabled`: a normal or Dash0-only session never
# installs it. Grafana Cloud's ingestion is untouched either way.

variable "dash0_operator_enabled" {
  description = <<-EOT
    Also run the Dash0 operator, which collects pod logs, Kubernetes metrics and events natively.
    Requires dash0_enabled. scripts/start.sh and stop.sh set this from DASH0_OPERATOR_ENABLED
    (via TF_VAR_dash0_operator_enabled).
  EOT
  type        = bool
  default     = false

  validation {
    condition     = !var.dash0_operator_enabled || var.dash0_enabled
    error_message = "dash0_operator_enabled needs dash0_enabled = true (the operator exports with 35-dash0's ingest token)."
  }
}

locals {
  dash0_operator_on = var.dash0_enabled && var.dash0_operator_enabled

  dash0_operator_namespace = "dash0-system"

  # The operator's OTLP/gRPC endpoint takes host:port, without the scheme 35-dash0 publishes.
  dash0_operator_endpoint = local.dash0_operator_on ? trimprefix(local.dash0.otlp_grpc_endpoint, "https://") : ""

  # What Alloy sends to Dash0 while the operator runs. Per *feature*, not per signal flag: the
  # `dash0_logs_enabled`/`dash0_metrics_enabled` switches are per destination and would also drop
  # the backend's OTLP logs and app metrics, which the operator does not collect. The operator
  # takes over cluster metrics (kubeletstats, k8s_cluster), Kubernetes events and pod logs, so
  # those three features keep only their Grafana Cloud destination. Cost metrics (OpenCost) and the
  # PostgreSQL integration stay with Alloy, as does everything arriving over OTLP.
  dash0_alloy_routes = {
    cluster_metrics = local.dash0_operator_on ? ["grafanaCloudPrometheus"] : local.dash0_routes.metrics
    cluster_events  = local.dash0_operator_on ? ["grafanaCloudLoki"] : local.dash0_routes.logs
    pod_logs        = local.dash0_operator_on ? ["grafanaCloudLoki"] : local.dash0_routes.logs
  }
}

resource "kubernetes_namespace_v1" "dash0_operator" {
  count = local.dash0_operator_on ? 1 : 0

  metadata {
    name = local.dash0_operator_namespace
  }
}

# Reuses 35-dash0's ingest token (logs, metrics, spans; scoped to the one dataset). The operator
# only exports, so the API-scoped token `apiEndpoint` would need is not required.
resource "kubernetes_secret_v1" "dash0_operator_token" {
  count = local.dash0_operator_on ? 1 : 0

  metadata {
    name      = "dash0-authorization-secret"
    namespace = kubernetes_namespace_v1.dash0_operator[0].metadata[0].name
  }

  data = {
    token = local.dash0.ingest_token
  }
}

resource "helm_release" "dash0_operator" {
  count = local.dash0_operator_on ? 1 : 0

  name       = "dash0-operator"
  repository = "https://dash0hq.github.io/dash0-operator"
  chart      = "dash0-operator"
  version    = "0.166.0" # latest as of 2026-12; verified via `helm search repo dash0-operator`
  namespace  = kubernetes_namespace_v1.dash0_operator[0].metadata[0].name

  values = [
    yamlencode({
      operator = {
        dash0Export = {
          enabled  = true
          endpoint = local.dash0_operator_endpoint
          dataset  = local.dash0.dataset
          secretRef = {
            name = kubernetes_secret_v1.dash0_operator_token[0].metadata[0].name
            key  = "token"
          }
        }
        clusterName = local.cluster_name

        # No injector webhook at all: the Shop backend already carries the Grafana OTel Java agent
        # and must not be instrumented twice (one set of spans per request).
        instrumentation = { enabled = false }

        # Operator-collected logs and events in every namespace except those opted out with the
        # label dash0.com/enable=false, since Alloy no longer sends pod logs to Dash0.
        autoMonitorNamespaces = { enabled = true }
        monitoringTemplate = {
          spec = {
            instrumentWorkloads = { mode = "none" }
            # ADR-0004: the backend ships its logs over OTLP, which Alloy already forwards to
            # Dash0; drop the operator's stdout copy. The operator copies pod annotations to
            # k8s.pod.annotation.<key> verbatim.
            filter = {
              logs = {
                log_record = [
                  "resource.attributes[\"k8s.pod.annotation.telemetry.rottlr.de/logs\"] == \"otlp\"",
                ]
              }
            }
          }
        }

        # Nothing sends OTLP to the node's host ports while instrumentation is off, and Alloy
        # keeps its own receivers.
        collectors = { disableHostPorts = true }
      }
    })
  ]
}
