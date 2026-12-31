resource "google_project_service" "firestore" {
  service            = "firestore.googleapis.com"
  disable_on_destroy = false
}

resource "google_firestore_database" "default" {
  name                    = "(default)"
  location_id             = "asia-northeast3"
  type                    = "FIRESTORE_NATIVE"
  database_edition        = "STANDARD"
  delete_protection_state = "DELETE_PROTECTION_ENABLED"

  depends_on = [google_project_service.firestore]
  lifecycle { prevent_destroy = true }
}

locals {
  firebase_dir = "${path.module}/../../../firebase"
  overrides    = jsondecode(file("${local.firebase_dir}/firestore.indexes.json")).fieldOverrides
}

# The API writes an absolute deadline. Firestore removes expired documents
# asynchronously, while the API checks the deadline on every shared read.
resource "google_firestore_field" "results" {
  for_each   = { for entry in local.overrides : "${entry.collectionGroup}/${entry.fieldPath}" => entry }
  database   = google_firestore_database.default.name
  collection = each.value.collectionGroup
  field      = each.value.fieldPath

  index_config {}
  dynamic "ttl_config" {
    for_each = try(each.value.ttl, false) ? [true] : []
    content {}
  }
  lifecycle {
    precondition {
      condition     = length(each.value.indexes) == 0
      error_message = "Only index exemptions are supported here."
    }
  }
}

resource "google_firebaserules_ruleset" "private" {
  source {
    files {
      name    = "firestore.rules"
      content = file("${local.firebase_dir}/firestore.rules")
    }
  }
  lifecycle { create_before_destroy = true }
}

resource "google_firebaserules_release" "firestore" {
  name         = "cloud.firestore"
  ruleset_name = "projects/${google_firestore_database.default.project}/rulesets/${google_firebaserules_ruleset.private.name}"
  depends_on   = [google_firestore_database.default]
}
