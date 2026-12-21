# Plan-only checks of the operator gate and Alloy's per-feature Dash0 routing, with every provider
# mocked and the upstream statefiles faked. Run: `tofu test` in this directory (after `tofu init`).

variables {
  cloudflare_api_token = "fake"
}

mock_provider "helm" {}
mock_provider "kubernetes" {}
mock_provider "kubectl" {}

override_data {
  target = data.terraform_remote_state.network
  values = { outputs = { aws_region = "eu-west-1" } }
}
override_data {
  target = data.terraform_remote_state.cluster
  values = {
    outputs = {
      cluster_name                       = "spyglass"
      cluster_endpoint                   = "https://example.invalid"
      cluster_certificate_authority_data = "ZmFrZQ=="
    }
  }
}
override_data {
  target = data.terraform_remote_state.grafana_cloud
  values = {
    outputs = {
      prometheus_remote_write_url = "https://prom.invalid"
      prometheus_username         = "1"
      prometheus_query_url        = "https://prom.invalid/api/prom"
      loki_url                    = "https://loki.invalid"
      loki_username               = "2"
      otlp_url                    = "https://otlp.invalid"
      otlp_username               = "3"
      destinations_token          = "t"
    }
  }
}
override_data {
  target = data.terraform_remote_state.dash0[0]
  values = {
    outputs = {
      otlp_grpc_endpoint = "https://ingress.eu-west-1.aws.dash0.com:4317"
      dataset            = "spyglass"
      ingest_token       = "dash0_sk_fake"
    }
  }
}

run "operator_off_by_default" {
  command = plan
  variables {
    dash0_enabled = true
  }
  assert {
    condition     = length(helm_release.dash0_operator) == 0
    error_message = "operator must not be installed without dash0_operator_enabled"
  }
  assert {
    condition     = contains(local.dash0_alloy_routes.pod_logs, "dash0") && contains(local.dash0_alloy_routes.cluster_metrics, "dash0") && contains(local.dash0_alloy_routes.cluster_events, "dash0")
    error_message = "without the operator Alloy keeps sending all features to Dash0"
  }
}

run "operator_takes_over_three_features" {
  command = plan
  variables {
    dash0_enabled          = true
    dash0_operator_enabled = true
  }
  assert {
    condition     = length(helm_release.dash0_operator) == 1 && helm_release.dash0_operator[0].version == "0.166.0"
    error_message = "operator installed at the pinned version"
  }
  assert {
    condition = !contains(local.dash0_alloy_routes.pod_logs, "dash0") && !contains(local.dash0_alloy_routes.cluster_metrics, "dash0") && !contains(local.dash0_alloy_routes.cluster_events, "dash0")
    error_message = "operator-owned features must not also go to Dash0 through Alloy"
  }
  assert {
    condition     = contains(local.dash0_routes.both, "dash0") && contains(local.dash0_routes.metrics, "dash0")
    error_message = "cost metrics and integrations stay with Alloy"
  }
  assert {
    condition     = local.dash0_operator_endpoint == "ingress.eu-west-1.aws.dash0.com:4317"
    error_message = "operator endpoint is host:port without scheme"
  }
  assert {
    condition     = !can(regex("dash0_sk_fake", helm_release.dash0_operator[0].values[0]))
    error_message = "token must travel via the Secret, not helm values"
  }
}

run "operator_without_dash0_is_rejected" {
  command = plan
  variables {
    dash0_operator_enabled = true
  }
  expect_failures = [var.dash0_operator_enabled]
}

run "operator_gate_off_leaves_grafana_only_routes" {
  command = plan
  assert {
    condition     = local.dash0_alloy_routes.pod_logs == ["grafanaCloudLoki"] && local.dash0_alloy_routes.cluster_metrics == ["grafanaCloudPrometheus"]
    error_message = "with Dash0 off the routes are the Grafana Cloud destinations only"
  }
}
