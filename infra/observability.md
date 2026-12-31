# Development observability

## Rollout

The application emits structured JSON to stdout on deployment. No tracing
agent or custom metric exporter is required. To provision monitoring, review
and apply the bootstrap IAM plan locally first. This grants the existing
Terraform identities permission to read or manage Monitoring resources.
Then use the [development plan and apply workflows](delivery.md) on main.
Review the plan for six policies, one dashboard and one HTTPS uptime check.
The development notification channel is referenced by resource name in
monitoring.tf. Update it if the owner replaces the billing email channel.

## Investigate a request

Copy the X-Request-ID response header into this Logs Explorer query.
Choose the development project and the time range around the request.

```text
resource.type="cloud_run_revision"
resource.labels.service_name="sadari-api"
jsonPayload.request_id="REPLACE_WITH_REQUEST_ID"
```

Inspect method, route template, status and duration_ms. If Cloud Run supplied
a trace ID, expand the parent request log to see related entries. For failures,
replace the last line with severity>=ERROR to find exceptions and stack traces.
A failure before response headers are sent can leave the caller without an ID.
Treat logs as private. Exception text and platform-generated URLs can include
application data. Review retention and access before enabling public traffic.

## Dashboard and email alerts

Open **Sadari development** in Cloud Monitoring. Request metrics cover the
whole service, including sign-in, assets, and synthetic checks. The dashboard
shows 5xx counts while the alert compares them to all requests.

| Signal | Trigger |
| --- | --- |
| Request volume | Over 300 requests/min for five minutes |
| 5xx ratio | Over 1% for five minutes using five-minute windows |
| Latency | Five-minute p95 over 1,000 ms for five minutes |
| Instance count | One-minute mean near two instances for ten minutes |
| Firestore | At least three non-OK operations within five minutes |
| Login page | Two or more failing checker locations |

The uptime check verifies TLS and the Google login marker every five minutes
from three regions. It does not authenticate or write game data. Confirm
the check passes and charts populate after deployment. For a notification
test, use a temporary policy with a low threshold and remove it after the
email arrives. No traffic or billing alert enforces a spending limit.

Three locations generate roughly 26,000 probes per 30-day month. Each probe
can start or keep a Cloud Run instance warm. Review the
[observability pricing](https://cloud.google.com/products/observability/pricing)
and the billing report after rollout. Adjust thresholds after collecting
a traffic baseline.
