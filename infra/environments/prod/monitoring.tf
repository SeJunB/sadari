# Reference the existing budget recipient by resource name only. Its address
# and lifecycle stay in the production project.
locals {
  notification_channel = "projects/sadari-prod/notificationChannels/6311873229212056372"
  host                 = google_firebase_hosting_site.prod.default_url
  run_filter = join(" AND ", [
    "resource.type = \"cloud_run_revision\"",
    "resource.labels.service_name = \"${google_cloud_run_v2_service.web.name}\"",
    "resource.labels.location = \"${google_cloud_run_v2_service.web.location}\"",
  ])
  requests = "${local.run_filter} AND metric.type = \"run.googleapis.com/request_count\""

  # Reuse the same windows and reducers in the dashboard and alerts.
  signals = {
    traffic = {
      title     = "Requests per minute"
      filter    = local.requests
      window    = "60s", align = "ALIGN_SUM", reduce = "REDUCE_SUM"
      threshold = 300, duration = "300s"
      help      = "Above 300 requests per minute for five minutes. Check request logs and the billing dashboard for unexpected traffic."
    }
    rejected = {
      title     = "4xx responses per minute"
      filter    = "${local.requests} AND metric.labels.response_code_class = \"4xx\""
      window    = "60s", align = "ALIGN_SUM", reduce = "REDUCE_SUM"
      threshold = 30, duration = "120s"
      help      = "Above 30 client errors per minute for two minutes. Check for unexpected request spikes, sign-in failures or broken clients before treating this as abuse."
    }
    errors = {
      title     = "5xx responses per five minutes"
      filter    = "${local.requests} AND metric.labels.response_code_class = \"5xx\""
      window    = "300s", align = "ALIGN_SUM", reduce = "REDUCE_SUM"
      threshold = 0.01, duration = "300s"
      help      = "More than 1% of requests returned 5xx for five minutes. Check ERROR logs and the serving revision. Low traffic can amplify a single error."
    }
    latency = {
      title     = "P95 request latency (ms)"
      filter    = "${local.run_filter} AND metric.type = \"run.googleapis.com/request_latencies\""
      window    = "300s", align = "ALIGN_DELTA", reduce = "REDUCE_PERCENTILE_95"
      threshold = 1000, duration = "300s"
      help      = "P95 exceeded one second for five minutes. Compare cold starts, instance count and Firestore failures."
    }
    instances = {
      title     = "Running instances (active and idle)"
      filter    = "${local.run_filter} AND metric.type = \"run.googleapis.com/container/instance_count\""
      window    = "60s", align = "ALIGN_MEAN", reduce = "REDUCE_SUM"
      threshold = 1.99, duration = "600s"
      help      = "The service has averaged two or more instances for ten minutes. Compare traffic and latency before changing capacity."
    }
    firestore = {
      title = "Firestore non-OK operations per five minutes"
      filter = join(" AND ", [
        "resource.type = \"firestore.googleapis.com/Database\"",
        "resource.labels.database_id = \"(default)\"",
        "metric.type = \"firestore.googleapis.com/api/request_count\"",
        "metric.labels.response_code != \"OK\"",
      ])
      window    = "300s", align = "ALIGN_SUM", reduce = "REDUCE_SUM"
      threshold = 2, duration = "0s"
      help      = "At least three non-OK Firestore operations in five minutes. Check response codes, including client permission denials."
    }
    uptime = {
      title = "Failing uptime checker locations"
      filter = join(" AND ", [
        "resource.type = \"uptime_url\"",
        "metric.type = \"monitoring.googleapis.com/uptime_check/check_passed\"",
        "metric.labels.check_id = \"${google_monitoring_uptime_check_config.site.uptime_check_id}\"",
      ])
      window    = "300s", align = "ALIGN_NEXT_OLDER", reduce = "REDUCE_COUNT_FALSE"
      threshold = 1, duration = "0s"
      help      = "Two or more locations failed to load the public landing page. Check Hosting routing, SSL and the Cloud Run revision."
    }
  }
}

resource "google_monitoring_uptime_check_config" "site" {
  display_name     = "Sadari production landing page"
  timeout          = "10s"
  period           = "300s"
  selected_regions = ["ASIA_PACIFIC", "EUROPE", "USA_OREGON"]
  monitored_resource {
    type = "uptime_url"
    labels = {
      project_id = google_cloud_run_v2_service.web.project
      host       = trimprefix(local.host, "https://")
    }
  }
  http_check {
    path         = "/"
    use_ssl      = true
    validate_ssl = true
    port         = 443
    headers      = { Accept = "text/html" }
  }
  content_matchers {
    content = "sadari-landing"
  }
}

resource "google_monitoring_alert_policy" "prod" {
  for_each              = local.signals
  display_name          = "Sadari production | ${each.key == "errors" ? "5xx rate above 1%" : each.value.title}"
  combiner              = "OR"
  notification_channels = [local.notification_channel]
  documentation {
    content   = each.value.help
    mime_type = "text/markdown"
  }
  alert_strategy { auto_close = "1800s" }
  conditions {
    display_name = each.value.help
    condition_threshold {
      filter          = each.value.filter
      comparison      = "COMPARISON_GT"
      threshold_value = each.value.threshold
      duration        = each.value.duration
      aggregations {
        alignment_period     = each.value.window
        per_series_aligner   = each.value.align
        cross_series_reducer = each.value.reduce
      }
      denominator_filter = each.key == "errors" ? local.requests : null
      dynamic "denominator_aggregations" {
        for_each = each.key == "errors" ? [true] : []
        content {
          alignment_period     = each.value.window
          per_series_aligner   = each.value.align
          cross_series_reducer = each.value.reduce
        }
      }
    }
  }
}

resource "google_monitoring_dashboard" "prod" {
  dashboard_json = jsonencode({
    displayName = "Sadari production"
    gridLayout = {
      columns = 2
      widgets = [for key in ["traffic", "rejected", "errors", "latency", "instances", "firestore", "uptime"] : {
        title = local.signals[key].title
        xyChart = {
          dataSets = [{
            plotType = "LINE"
            timeSeriesQuery = {
              timeSeriesFilter = {
                filter = local.signals[key].filter
                aggregation = {
                  alignmentPeriod    = local.signals[key].window
                  perSeriesAligner   = local.signals[key].align
                  crossSeriesReducer = local.signals[key].reduce
                }
              }
            }
          }]
        }
      }]
    }
  })
}
