locals {
  tf_runners = toset(["plan", "apply"])
}

resource "google_project_iam_custom_role" "state_list" {
  role_id     = "sadariStateList"
  title       = "List Terraform workspaces"
  permissions = ["storage.objects.list"]
}

# GCS workspace discovery requires listing the bucket. Object access is
# constrained separately to the development state and its lock.
resource "google_project_iam_custom_role" "state_access" {
  for_each = local.tf_runners
  role_id  = "sadariState${title(each.key)}"
  title    = "Sadari development state ${each.key}"
  permissions = each.key == "plan" ? ["storage.objects.get"] : [
    "storage.objects.get", "storage.objects.create", "storage.objects.delete"
  ]
}

resource "google_project_iam_custom_role" "refresh" {
  role_id = "sadariTerraformRead"
  title   = "Read Sadari development infrastructure"
  permissions = [
    "serviceusage.services.use", "serviceusage.services.get", "serviceusage.services.list",
    "resourcemanager.projects.get", "resourcemanager.projects.getIamPolicy",
    "run.services.get", "run.services.getIamPolicy", "artifactregistry.repositories.get",
    "iam.roles.get", "iam.serviceAccounts.get", "datastore.databases.get",
    "datastore.indexes.get", "firebaserules.rulesets.get", "firebaserules.releases.get",
    "firebase.projects.get", "firebasehosting.sites.get",
    "monitoring.alertPolicies.get", "monitoring.dashboards.get", "monitoring.uptimeCheckConfigs.get"
  ]
}

resource "google_project_iam_member" "refresh" {
  for_each = local.tf_runners
  project  = local.project
  member   = google_service_account.ci[each.key].member
  role     = google_project_iam_custom_role.refresh.name
}

# IAM bindings, service activation, billing and bootstrap changes stay local.
resource "google_project_iam_member" "infra_changes" {
  for_each = toset([
    "roles/datastore.indexAdmin", "roles/firebaserules.admin", "roles/firebasehosting.admin",
    "roles/monitoring.dashboardEditor", "roles/monitoring.alertPolicyEditor",
    "roles/monitoring.uptimeCheckConfigEditor"
  ])
  project = local.project
  member  = google_service_account.ci["apply"].member
  role    = each.key
}

resource "google_artifact_registry_repository_iam_member" "apply" {
  location   = local.region
  repository = "sadari-api"
  role       = "roles/artifactregistry.reader"
  member     = google_service_account.ci["apply"].member
}
