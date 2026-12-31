provider "google-beta" {
  project               = "sadari-prod"
  billing_project       = "sadari-prod"
  user_project_override = true
}

import {
  to = google_firebase_hosting_site.prod
  id = "projects/sadari-prod/sites/sadari-prod"
}

resource "google_firebase_hosting_site" "prod" {
  provider = google-beta
  site_id  = "sadari-prod"
  lifecycle { prevent_destroy = true }
}

resource "google_firebase_hosting_version" "web" {
  provider = google-beta
  site_id  = google_firebase_hosting_site.prod.site_id
  config {
    rewrites {
      glob = "**"
      run {
        service_id = google_cloud_run_v2_service.web.name
        region     = google_cloud_run_v2_service.web.location
      }
    }
  }
  lifecycle { create_before_destroy = true }
}
resource "google_firebase_hosting_release" "web" {
  # Imported releases omit version_name. Publish when the managed version changes.
  lifecycle {
    ignore_changes        = [version_name]
    replace_triggered_by  = [google_firebase_hosting_version.web]
    create_before_destroy = true
  }
  channel_id   = "live"
  provider     = google-beta
  site_id      = google_firebase_hosting_site.prod.site_id
  version_name = google_firebase_hosting_version.web.name
  depends_on   = [google_cloud_run_v2_service_iam_member.hosting]
}
