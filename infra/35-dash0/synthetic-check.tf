# Dash0 counterpart of the Grafana Cloud `shop-health` check
# (30-grafana-cloud/synthetic-monitoring.tf): GET the Shop's health endpoint every 5 minutes,
# assert HTTP 200. Created and destroyed with the session like the rest of this component.
#
# The Grafana check hard-codes its target and no shared source exists today, so this repeats it:
# keep the two URLs in sync.
#
# Deliberate differences from the Grafana check:
# - One location (`de-frankfurt`, id taken from the provider docs) instead of Frankfurt + Paris.
#   Dash0 documents no list of location ids and no Paris equivalent was verified, and a wrong id
#   would fail the apply. Query GET /api/synthetic-checks/locations with the admin token to pick
#   a second one.
# - No `retries` block, since the Grafana check does not retry either.
# - Dash0 only supports HTTP checks, so Grafana's browser check (`shop-homepage-browser`) has no
#   counterpart here (spec #4 comparison note).
locals {
  shop_health_url = "https://shop.rottlr.de/api/health"
}

resource "dash0_synthetic_check" "shop_health" {
  dataset = var.dash0_dataset

  synthetic_check_yaml = <<-YAML
    kind: Dash0SyntheticCheck
    metadata:
      name: shop-health
    spec:
      enabled: true
      plugin:
        display:
          name: shop-health
        kind: http
        spec:
          request:
            method: get
            url: ${local.shop_health_url}
            queryParameters: []
            headers: []
            redirects: follow
            tls:
              allowInsecure: false
            tracing:
              addTracingHeaders: true
          assertions:
            criticalAssertions:
              - kind: status_code
                spec:
                  value: "200"
                  operator: is
      schedule:
        interval: 5m
        locations:
          - de-frankfurt
        strategy: all_locations
  YAML
}
