# Production can publish revisions, but cannot read state or administer infrastructure.
resource "google_iam_workload_identity_pool" "actions" {
  workload_identity_pool_id = "sadari-prod-actions"
}

resource "google_iam_workload_identity_pool_provider" "github" {
  workload_identity_pool_id          = google_iam_workload_identity_pool.actions.workload_identity_pool_id
  workload_identity_pool_provider_id = "github"
  oidc { issuer_uri = "https://token.actions.githubusercontent.com" }
  attribute_mapping = {
    "google.subject"          = "assertion.sub"
    "attribute.repository_id" = "assertion.repository_id"
  }
  attribute_condition = <<-CEL
    assertion.repository_owner_id == '59495079' &&
    assertion.repository_id == '1514664133' &&
    assertion.actor_id == '59495079' &&
    assertion.ref == 'refs/heads/main' &&
    assertion.event_name == 'workflow_dispatch' &&
    assertion.environment == 'production' &&
    assertion.workflow_ref == 'SeJunB/sadari/.github/workflows/deploy-prod.yml@refs/heads/main' &&
    (!has(assertion.job_workflow_ref) || assertion.workflow_ref == assertion.job_workflow_ref)
  CEL
}

resource "google_service_account" "deploy" {
  account_id   = "sadari-ci-deploy"
  display_name = "Sadari production releases"
}

resource "google_service_account_iam_member" "federation" {
  service_account_id = google_service_account.deploy.name
  role               = "roles/iam.workloadIdentityUser"
  member             = "principalSet://iam.googleapis.com/${google_iam_workload_identity_pool.actions.name}/attribute.repository_id/1514664133"
}

resource "google_artifact_registry_repository_iam_member" "publish" {
  location   = google_cloud_run_v2_service.web.location
  repository = "sadari-api"
  role       = "roles/artifactregistry.writer"
  member     = google_service_account.deploy.member
}

resource "google_cloud_run_v2_service_iam_member" "deploy" {
  location = google_cloud_run_v2_service.web.location
  name     = google_cloud_run_v2_service.web.name
  role     = "roles/run.developer"
  member   = google_service_account.deploy.member
}

resource "google_service_account_iam_member" "runtime" {
  service_account_id = google_service_account.api.name
  role               = "roles/iam.serviceAccountUser"
  member             = google_service_account.deploy.member
}
