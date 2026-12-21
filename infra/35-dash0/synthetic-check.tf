# Dash0 counterpart of the Grafana Cloud `shop-health` check
# (30-grafana-cloud/synthetic-monitoring.tf): GET the Shop's health endpoint every 5 minutes,
# assert a 2xx response. Created and destroyed with the session like the rest of this component.
#
# The Grafana check hard-codes its target and no shared source exists today, so this repeats it.
# TODO: derive both URLs from one source (a shared variable or a 10-network/40-platform output)
# instead of keeping them in sync by hand.
#
# Kept on equal terms with the Grafana check (plain GET, no trace propagation, any 2xx accepted,
# two European probes), so the comparison measures the products and not the check settings.
#
# Deliberate differences from the Grafana check:
# - `be-brussels` instead of Paris: Dash0 has no Paris location. Valid ids (GET
#   /api/synthetic-checks/locations, verified on #9): be-brussels, uk-london, de-frankfurt,
#   us-oregon, us-north-virginia, au-melbourne. Brussels is the closest to Paris.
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
              addTracingHeaders: false
          assertions:
            criticalAssertions:
              # Grafana's default: any 2xx passes. Both assertions must hold.
              - kind: status_code
                spec:
                  value: "200"
                  operator: gte
              - kind: status_code
                spec:
                  value: "300"
                  operator: lt
      schedule:
        interval: 5m
        locations:
          - de-frankfurt
          - be-brussels
        strategy: all_locations
  YAML
}
