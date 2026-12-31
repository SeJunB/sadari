# Production rollout

Run each section separately from the repository root. Stop on any error. Use the project owner account for the first deployment. Keep the active development project unchanged.

## Existing resources

Firebase project `sadari-prod` (982036785284) owns the default Hosting site and Android registration for `com.sejunb.sadari`. Terraform imports the default site on first apply. The project, Android registration, notification channel and billing budget are managed separately from runtime Terraform. The $5 production monthly budget emails administrators and the existing Outlook recipient at 50%, 90%, 100% and 150% of actual spend. The account-wide budget also includes production. Neither caps spending.

## 1. Bootstrap once

Use the local state instructions only for the first creation. If the bucket already exists, copy the backend file first and initialize against GCS. Never start a second local state for an existing deployment. Use Google application default credentials with access to production. Check the active identity and billing link.

```sh
gcloud auth list --filter=status:ACTIVE
gcloud billing projects describe sadari-prod
terraform -chdir=infra/bootstrap-prod init -lockfile=readonly
terraform -chdir=infra/bootstrap-prod plan -out=bootstrap.tfplan
```

Expect a new versioned Seoul state bucket with owner access, API enablement and an Artifact Registry repository. Check that all changes target production. After reviewing the plan, apply and accept Terraform's prompt to migrate local state.

```sh
terraform -chdir=infra/bootstrap-prod apply bootstrap.tfplan
cp infra/bootstrap-prod/backend.tf.example infra/bootstrap-prod/backend.tf
terraform -chdir=infra/bootstrap-prod init -migrate-state -lockfile=readonly
terraform -chdir=infra/bootstrap-prod state list
gcloud storage ls gs://sadari-prod-982036785284-tfstate/bootstrap/
```

On subsequent checkouts copy the example to backend.tf before running init. Keep state backups, plans and variables out of Git.

## 2. Publish the first image

Use a clean checkout of the approved main commit once CI passes. This builds the API and public HTML pages without Flutter. Review the privacy and terms pages before publishing.

```sh
(
  set -eu
  git fetch origin main
  test "$(git rev-parse HEAD)" = "$(git rev-parse origin/main)"
  git diff --quiet HEAD -- apis
  image=asia-northeast3-docker.pkg.dev/sadari-prod/sadari-api/web
  tag=$(git rev-parse HEAD)
  gcloud auth configure-docker asia-northeast3-docker.pkg.dev
  docker buildx build --platform linux/amd64 --push -t "$image:$tag" apis
  digest=$(gcloud artifacts docker images describe "$image:$tag" --project=sadari-prod --format='value(image_summary.digest)')
  echo "$digest" | grep -Eq '^sha256:[a-f0-9]{64}$'
  printf 'initial_digest = "%s"\n' "$digest" > infra/environments/prod/terraform.tfvars
)
```

Keep the initial digest for recovery. Terraform ignores image changes after service creation so approved releases and rollbacks own traffic.

## 3. Review and deploy

```sh
terraform -chdir=infra/environments/prod init -lockfile=readonly
terraform -chdir=infra/environments/prod plan -out=release.tfplan
```

Check the project and existing Hosting site import. Verify Seoul for the default Firestore database before creating it. Review private Firestore rules, TTL, Cloud Run public access, the runtime service account, seven alerts and GitHub federation. Applying makes the service public and starts uptime probes.

```sh
terraform -chdir=infra/environments/prod apply release.tfplan
python3 ci/smoke_prod.py https://sadari-prod.web.app
```

Verify the dashboard receives traffic and confirm alert delivery. Check a signed Android game and its shared link before release. See [Android App Check and traffic alarms](../docs/production-readiness.md). Register the Play app signing certificate in Firebase and link Play Integrity to production. Keep game creation protected if attestation is pending.

## 4. Subsequent releases

In GitHub Settings → Environments create production, restrict it to main and add a required reviewer where available. For a solo reviewer allow self-review. Run Deploy production manually as the repository owner on main and supply the full reviewed main SHA. The job checks main again before cloud authentication. No push triggers a production release. The deployer has no Terraform state grants. Production Terraform remains owner-operated.

The workflow checks a tagged Cloud Run candidate before switching traffic. It checks Firebase Hosting after promotion and restores the prior revision if that check fails. For manual rollback supply the current main SHA and a previously verified sadari-api revision as rollback_revision. No image build is needed for rollback.
