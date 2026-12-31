terraform {
  required_providers {
    google = {
      source  = "hashicorp/google"
      version = ">= 7, < 9"
    }
  }
}

provider "google" {
  project = "sadari-dev-56ece"
}

resource "google_storage_bucket" "state" {
  name                        = "sadari-dev-56ece-tfstate"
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
      members = ["projectOwner:sadari-dev-56ece"]
    }]
  })
}
