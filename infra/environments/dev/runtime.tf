resource "google_project_service" "runtime" {
  for_each           = toset(["iam.googleapis.com", "artifactregistry.googleapis.com"])
  service            = each.value
  disable_on_destroy = false
}

resource "google_artifact_registry_repository" "api" {
  location      = google_firestore_database.default.location_id
  repository_id = "sadari-api"
  format        = "DOCKER"

  depends_on = [google_project_service.runtime["artifactregistry.googleapis.com"]]
}

resource "google_service_account" "api" {
  account_id   = "sadari-api"
  display_name = "Sadari API runtime"
  depends_on   = [google_project_service.runtime["iam.googleapis.com"]]
}

# The repository uses document.create and document.get with explicit UUIDs.
# Firestore handles deletion through TTL without granting the API delete access.
resource "google_project_iam_custom_role" "results" {
  role_id     = "sadariGameResults"
  title       = "Sadari game result creator and reader"
  permissions = ["datastore.entities.create", "datastore.entities.get"]
  depends_on  = [google_project_service.runtime["iam.googleapis.com"]]
}

resource "google_project_iam_member" "api" {
  project = google_service_account.api.project
  role    = google_project_iam_custom_role.results.name
  member  = google_service_account.api.member

  condition {
    title      = "Default Firestore database only"
    expression = "resource.name == 'projects/${google_firestore_database.default.project}/databases/(default)'"
  }
}
