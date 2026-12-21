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

# The one place the variant's hostname is written (variable default). 40-platform reads it for
# the Certificate and the DNS name, and passes it on to deploy-shop.sh.
output "frontend_hostname" {
  description = "Hostname of the Dash0 frontend variant."
  value       = var.dash0_frontend_hostname
}

# Consumed by scripts/deploy-shop.sh for the Dash0 frontend variant (#7). The endpoint is the
# existing `otlp_http_endpoint`; deploy-shop.sh refuses to deploy the variant if either is empty.
output "web_sdk_token" {
  description = "Public (dash0_pk_) token for the Dash0 frontend variant's Web SDK: minted here, or the manual `dash0_web_sdk_token` fallback."
  value       = var.dash0_web_sdk_token != "" ? var.dash0_web_sdk_token : dash0_auth_token.web_sdk[0].token
  sensitive   = true # public by design; marked to keep it out of plan output
}
