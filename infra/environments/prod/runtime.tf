resource "google_service_account" "api" {
  account_id   = "sadari-api"
  display_name = "Sadari API runtime"
}

# The repository uses document.create and document.get with explicit UUIDs.
# Firestore handles deletion through TTL without granting the API delete access.
resource "google_project_iam_custom_role" "results" {
  role_id     = "sadariGameResults"
  title       = "Sadari game result creator and reader"
  permissions = ["datastore.entities.create", "datastore.entities.get"]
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
