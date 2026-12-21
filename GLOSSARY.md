# Grafana Cloud Test Stack

A disposable EKS-based environment that generates realistic, continuous telemetry for
evaluating observability products. Grafana Cloud is the primary one: the stack exists to
exercise its Cloud-exclusive features (Kubernetes, Application, Frontend, and Database
Observability). Other products are compared against it, side by side, on the same telemetry.

## Language

**Ephemeral cluster**:
The EKS Auto Mode cluster, created and destroyed per working session. Nothing on it is
precious; everything must be reproducible from this repo.
_Avoid_: dev cluster, staging

**Shop**:
The three-tier demo application (React frontend, Spring Boot backend, PostgreSQL) whose
sole purpose is to generate telemetry. It sells observation gear — telescopes, binoculars,
magnifying glasses — and lives at shop.rottlr.de. Entities: Product, Customer, Order,
OrderItem, Review.
_Avoid_: the app, demo app, sample app

**Planted fault**:
A defect built into the Shop on purpose — a slow query, an N+1 endpoint, a sporadic
error — so the observability features have real problems to surface.
_Avoid_: bug, issue

**Session**:
One working period during which the ephemeral cluster exists — spin up, use, tear down.
Telemetry outlives a session (it lives in Grafana Cloud); cluster state does not.

**Baseline run**:
A deliberate multi-day session left running so that Grafana Cloud's ML, anomaly-baseline,
and forecasting features accumulate enough continuous data to activate.

**Platform**:
The tofu-managed in-cluster foundation: k8s-monitoring chart, CloudNativePG, cert-manager,
Envoy Gateway, external-dns. Deployed and destroyed with the cluster, distinct from the Shop.
_Avoid_: infra (that's the AWS layer), base

**Service identity**:
The name a workload is known by across every signal — traces, metrics and logs alike. It is
the OTel `service.name` the application asserts about itself (`spyglass-backend`), never the
Kubernetes workload name (`backend`). A workload declares it once; the Platform propagates it.
_Avoid_: service name (ambiguous — the Kubernetes workload name is not it), job, app name

**Instrumented workload**:
A workload that emits its own telemetry over OTLP because it carries an OTel SDK. Distinct
from every other workload in the cluster, whose telemetry the Platform collects on its behalf.
A workload is one or the other for a given signal, never both.
_Avoid_: OTel app, traced service

**Load generator**:
The in-cluster k6 workload that produces continuous HTTP/API traffic against the Shop
backend.
_Avoid_: traffic generator, stress test

**Browser loop**:
The in-cluster headless-browser workload that drives one frontend variant like a user,
producing the browser telemetry that frontend monitoring needs (Faro telemetry for
Frontend Observability). There is one per running frontend variant, all running the same
script. Distinct from the load generator: HTTP-only load produces no frontend telemetry.
_Avoid_: synthetic user, bot

**Observability backend**:
A product that receives the stack's telemetry and lets you store, query and visualise it —
Grafana Cloud, Dash0, or a self-hosted stack. Grafana Cloud is the primary one; every other
is optional and compared against it. One observability backend may expose several ingestion
endpoints (Grafana Cloud has separate ones for metrics, logs, OTLP and Faro).
_Avoid_: backend (that's the Shop's Spring Boot service), vendor (excludes self-hosted),
destination (one ingestion endpoint, not the product)

**Backend comparison**:
Running a second observability backend beside Grafana Cloud for a bounded period, so both
receive the same telemetry, and recording how each surfaces the same planted faults.
_Avoid_: evaluation, bake-off

**Frontend variant**:
One deployment of the Shop frontend, identified by the browser SDK it was explicitly
configured to carry. The Faro variant is the default and always runs. Other variants exist
only during a backend comparison, each on its own hostname, sharing the same backend and
database. Every variant has the same service identity: they are all the same application.
_Avoid_: second frontend, Dash0 frontend, frontend copy
