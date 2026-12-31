provider "google-beta" {
  project               = "sadari-dev-56ece"
  billing_project       = "sadari-dev-56ece"
  user_project_override = true
}

resource "google_firebase_hosting_site" "dev" {
  provider = google-beta
  site_id  = "sadari-dev-56ece"
  lifecycle { prevent_destroy = true }
}

resource "google_firebase_hosting_version" "web" {
  provider = google-beta
  site_id  = google_firebase_hosting_site.dev.site_id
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
  site_id      = google_firebase_hosting_site.dev.site_id
  version_name = google_firebase_hosting_version.web.name
  depends_on   = [google_cloud_run_v2_service_iam_member.hosting]
}
