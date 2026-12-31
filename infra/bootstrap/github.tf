# Only the repository's protected main branch may request cloud access.
locals {
  project = "sadari-dev-56ece"
  region  = "asia-northeast3"
  workflows = {
    deploy = "deploy-dev.yml"
    plan   = "terraform-plan.yml"
    apply  = "terraform-apply.yml"
  }
  workflow_path = "SeJunB/sadari/.github/workflows"
}

resource "google_project_service" "sts" {
  service            = "sts.googleapis.com"
  disable_on_destroy = false
}

resource "google_iam_workload_identity_pool" "actions" {
  workload_identity_pool_id = "sadari-actions"
  depends_on                = [google_project_service.sts]
}

resource "google_iam_workload_identity_pool_provider" "github" {
  workload_identity_pool_id          = google_iam_workload_identity_pool.actions.workload_identity_pool_id
  workload_identity_pool_provider_id = "github"
  oidc { issuer_uri = "https://token.actions.githubusercontent.com" }
  attribute_mapping = {
    "google.subject"     = "assertion.sub"
    "attribute.workflow" = "assertion.workflow_ref.extract('workflows/{file}@')"
  }
  attribute_condition = <<-CEL
    assertion.repository_owner_id == '59495079' &&
    assertion.repository_id == '1514664133' &&
    assertion.ref == 'refs/heads/main' &&
    (!has(assertion.job_workflow_ref) || assertion.workflow_ref == assertion.job_workflow_ref) &&
    (
      (assertion.workflow_ref == '${local.workflow_path}/deploy-dev.yml@refs/heads/main' &&
       assertion.event_name == 'push') ||
      (assertion.actor_id == '59495079' && assertion.event_name == 'workflow_dispatch' &&
       assertion.workflow_ref in [${join(", ", [for file in values(local.workflows) : "'${local.workflow_path}/${file}@refs/heads/main'"])}])
    )
  CEL
}

resource "google_service_account" "ci" {
  for_each     = local.workflows
  account_id   = "sadari-ci-${each.key}"
  display_name = "Sadari development CI ${each.key}"
}

resource "google_service_account_iam_member" "federation" {
  for_each           = local.workflows
  service_account_id = google_service_account.ci[each.key].name
  role               = "roles/iam.workloadIdentityUser"
  member             = "principalSet://iam.googleapis.com/${google_iam_workload_identity_pool.actions.name}/attribute.workflow/${each.value}"
}

resource "google_artifact_registry_repository_iam_member" "publish" {
  location   = local.region
  repository = "sadari-api"
  role       = "roles/artifactregistry.writer"
  member     = google_service_account.ci["deploy"].member
}

resource "google_cloud_run_v2_service_iam_member" "deploy" {
  for_each = toset(["deploy", "apply"])
  location = local.region
  name     = "sadari-api"
  role     = "roles/run.developer"
  member   = google_service_account.ci[each.key].member
}

resource "google_service_account_iam_member" "runtime" {
  for_each           = toset(["deploy", "apply"])
  service_account_id = "projects/${local.project}/serviceAccounts/sadari-api@${local.project}.iam.gserviceaccount.com"
  role               = "roles/iam.serviceAccountUser"
  member             = google_service_account.ci[each.key].member
}
