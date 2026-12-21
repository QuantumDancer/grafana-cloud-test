variable "dash0_auth_token" {
  description = <<-EOT
    Bootstrap admin token (dash0_sk_...), created once by hand in Dash0 Settings > Auth Tokens.
    Must have All permissions (*), All datasets and no signal restriction, otherwise managing
    auth tokens fails with a 403.
  EOT
  type        = string
  sensitive   = true
}

variable "dash0_api_url" {
  description = "Dash0 API base URL for the org's region (not the ingress URL)."
  type        = string
  default     = "https://api.eu-west-1.aws.dash0.com"
}

variable "dash0_otlp_grpc_endpoint" {
  description = "Dash0 OTLP/gRPC ingress URL for the org's region, with scheme and port. Alloy's destination."
  type        = string
  default     = "https://ingress.eu-west-1.aws.dash0.com:4317"
}

variable "dash0_otlp_http_endpoint" {
  description = "Dash0 OTLP/HTTP ingress base URL (no /v1/* suffix). Also the browser Web SDK's endpoint."
  type        = string
  default     = "https://ingress.eu-west-1.aws.dash0.com"
}

variable "dash0_dataset" {
  description = "Slug of the pre-existing, hand-created dataset every signal is written to."
  type        = string
  default     = "spyglass"
}
