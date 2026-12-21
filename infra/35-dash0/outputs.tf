# Consumed by 40-platform (via `data.terraform_remote_state.dash0`, only when Dash0 is enabled)
# to build the k8s-monitoring chart's `dash0` destination.
output "otlp_grpc_endpoint" {
  description = "Dash0 OTLP/gRPC ingress URL (scheme and port included) for Alloy."
  value       = var.dash0_otlp_grpc_endpoint
}

output "otlp_http_endpoint" {
  description = "Dash0 OTLP/HTTP ingress base URL; also the Web SDK's endpoint."
  value       = var.dash0_otlp_http_endpoint
}

output "dataset" {
  description = "Dash0 dataset slug every signal is written to."
  value       = var.dash0_dataset
}

output "ingest_token" {
  description = "Dataset-scoped ingest token (logs, metrics, spans) for Alloy's Dash0 destination."
  value       = dash0_auth_token.ingest.token
  sensitive   = true
}
