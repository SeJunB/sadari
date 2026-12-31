variable "initial_digest" {
  type        = string
  description = "Immutable API image digest for first deployment or service recovery."
  validation {
    condition     = can(regex("^sha256:[a-f0-9]{64}$", var.initial_digest))
    error_message = "Provide the full Artifact Registry SHA-256 digest."
  }
}

resource "google_cloud_run_v2_service" "web" {
  name                = "sadari-api"
  location            = google_firestore_database.default.location_id
  deletion_protection = true
  ingress             = "INGRESS_TRAFFIC_ALL"
  # The delivery workflow owns revision selection and rollback.
  lifecycle {
    ignore_changes = [client, client_version, template[0].revision, template[0].containers[0].image, traffic]
  }
  template {
    service_account = google_service_account.api.email
    scaling {
      min_instance_count = 0
      max_instance_count = 2
    }
    containers {
      image = "asia-northeast3-docker.pkg.dev/sadari-prod/sadari-api/web@${var.initial_digest}"
      resources {
        startup_cpu_boost = true
        cpu_idle          = true
        limits            = { cpu = "1000m", memory = "512Mi" }
      }
      env {
        name  = "ENVIRONMENT"
        value = "prod"
      }
      env {
        name  = "FIRESTORE_PROJECT_ID"
        value = google_firestore_database.default.project
      }
      env {
        name  = "FIREBASE_ANDROID_APP_ID"
        value = "1:982036785284:android:1895db0da63faecdc1bad1"
      }
      env {
        name  = "GAME_RESULT_RETENTION_DAYS"
        value = "7"
      }
    }
  }
}

# Shared results are public. The API verifies App Check before game creation.
resource "google_cloud_run_v2_service_iam_member" "hosting" {
  name     = google_cloud_run_v2_service.web.name
  location = google_cloud_run_v2_service.web.location
  role     = "roles/run.invoker"
  member   = "allUsers"
}
