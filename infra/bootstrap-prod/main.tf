terraform {
  required_providers {
    google = {
      source  = "hashicorp/google"
      version = ">= 7, < 9"
    }
  }
}

provider "google" {
  project = "sadari-prod"
}

resource "google_storage_bucket" "state" {
  name                        = "sadari-prod-982036785284-tfstate"
  location                    = "ASIA-NORTHEAST3"
  uniform_bucket_level_access = true
  public_access_prevention    = "enforced"
  force_destroy               = false

  versioning {
    enabled = true
  }

  lifecycle {
    prevent_destroy = true
  }
}

# Replace the new bucket's default project viewer and editor grants.
# Project-level IAM still applies independently.
resource "google_storage_bucket_iam_policy" "state" {
  bucket = google_storage_bucket.state.name
  policy_data = jsonencode({
    bindings = [{
      role    = "roles/storage.admin"
      members = ["projectOwner:sadari-prod"]
    }]
  })
}

resource "google_project_service" "api" {
  for_each = toset([
    "artifactregistry.googleapis.com", "cloudresourcemanager.googleapis.com",
    "firebaseappcheck.googleapis.com", "firebasehosting.googleapis.com",
    "firebaserules.googleapis.com", "firestore.googleapis.com",
    "iam.googleapis.com", "iamcredentials.googleapis.com", "logging.googleapis.com",
    "monitoring.googleapis.com", "run.googleapis.com", "sts.googleapis.com",
  ])
  service            = each.value
  disable_on_destroy = false
}

resource "google_artifact_registry_repository" "api" {
  location      = "asia-northeast3"
  repository_id = "sadari-api"
  format        = "DOCKER"
  depends_on    = [google_project_service.api["artifactregistry.googleapis.com"]]
}
