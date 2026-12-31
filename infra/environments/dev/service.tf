variable "owner_email" {
  type      = string
  sensitive = true
}
variable "google_client_id" {
  type = string
}

resource "google_cloud_run_v2_service" "web" {
  name                = "sadari-api"
  location            = google_artifact_registry_repository.api.location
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
      image = "asia-northeast3-docker.pkg.dev/sadari-dev-56ece/sadari-api/web@sha256:fd35bf6e3ef40d8217526137f014c9fe6e22684c4b1c89be426dd45b2efa6c11"
      resources {
        startup_cpu_boost = true
        cpu_idle          = true
        limits            = { cpu = "1000m", memory = "512Mi" }
      }
      env {
        name  = "ENVIRONMENT"
        value = "dev"
      }
      env {
        name  = "FIRESTORE_PROJECT_ID"
        value = google_firestore_database.default.project
      }
      env {
        name  = "OWNER_EMAIL"
        value = var.owner_email
      }
      env {
        name  = "GOOGLE_CLIENT_ID"
        value = var.google_client_id
      }
    }
  }
}

# Hosting needs to reach the login route. FastAPI protects all application routes.
resource "google_cloud_run_v2_service_iam_member" "hosting" {
  name     = google_cloud_run_v2_service.web.name
  location = google_cloud_run_v2_service.web.location
  role     = "roles/run.invoker"
  member   = "allUsers"
}
