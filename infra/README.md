# Sadari development infrastructure

For the isolated production project, see the [production runbook](production.md).

All three Terraform roots use the versioned GCS bucket
`sadari-dev-56ece-tfstate` in Seoul (asia-northeast3). The bootstrap
root manages the bucket and the GitHub federation trust. The billing
root manages the account budget and notification channel. These two
roots are administered locally by the project owner. Only the development
root is available to Terraform workflows. See [delivery](delivery.md).

## Existing environment

Authenticate using `gcloud auth application-default login`. For an existing checkout with the old dev backend, use
`terraform -chdir=infra/environments/dev init -reconfigure` once. The owner
has already migrated the state. Do not copy the old state back. From the
repository root run these commands for each root you need.

```sh
terraform -chdir=infra/bootstrap init
terraform -chdir=infra/bootstrap plan
terraform -chdir=infra/billing init
terraform -chdir=infra/billing plan
terraform -chdir=infra/environments/dev init
terraform -chdir=infra/environments/dev plan
```

Store billing_account and alert_email in infra/billing/terraform.tfvars.
Store owner_email and google_client_id in infra/environments/dev/terraform.tfvars.
Both files are ignored by Git. Treat state, local backups and saved plans as sensitive.
Check that the expected resources appear in `terraform state list`
before applying changes. Stop if Terraform proposes recreating them.

## Initial setup for a new project only

Use a fresh directory with a unique bucket name and update all project
IDs and owner grants. Start the bootstrap root without backend.tf so
Terraform uses local state. Review and apply the bucket and access policy.
Back up the local state securely. Add the GCS backend with the bootstrap
prefix and run `terraform init -migrate-state`. Use a separate prefix for
each environment. Verify state contents and run a plan after migration.
Never rerun the local bootstrap against an existing bucket.

## Development Firestore

The development root manages the default Native Mode database in Seoul.
Database deletion protection is enabled. Client rules deny direct access.
The API uses its runtime identity to read and create documents.

Edit the rules and field exemptions in firebase/. The development root reads
those files during planning. It currently supports field overrides with
empty index lists. Add Terraform resources for any future composite indexes.
The TTL policy uses the timestamp in game_results.expires_at. The API sets
the seven-day default and enforces it even before Firestore deletes the data.

## API runtime

The sadari-api runtime service account has a database-scoped role for
creating and reading individual documents by ID. This applies to every
collection in the default development database. Revisit this scope before
adding unrelated data. The role excludes listing, updating and deleting.
Use a separate identity for builds and deployments.

The private Docker repository is
`asia-northeast3-docker.pkg.dev/sadari-dev-56ece/sadari-api`.
Terraform manages the Cloud Run service and Firebase Hosting rewrite.
Use the development Terraform root for changes to the site. Running
firebase deploy for Hosting can cause drift. The OAuth web client is
configured separately in Google Auth Platform. Its authorized JavaScript
origin must be https://sadari-dev-56ece.web.app.

Cloud Run allows unauthenticated invocation so that Firebase Hosting can
reach the sign-in screen. FastAPI verifies Google's ID token and the
configured owner's verified Gmail address on every protected request.
Only deploy images with the development access middleware enabled.
Keep ENVIRONMENT=dev. The native Flutter client needs its own sign-in
integration before it can use this protected API.

### Updating the development image

Merge a reviewed application change into main or run Deploy development
manually. Terraform uses the initial digest in service.tf only for creation.
The [deployment workflow](delivery.md) manages later images and traffic.

## Read-only verification

Run the blocks in order from the repository root.
Keep the results private because billing and IAM output can include
account IDs and email addresses. Use a fresh terminal for these session defaults.

```bash
export CLOUDSDK_CORE_PROJECT=sadari-dev-56ece
export CLOUDSDK_BILLING_QUOTA_PROJECT="$CLOUDSDK_CORE_PROJECT"
project="$CLOUDSDK_CORE_PROJECT"
bucket="gs://$project-tfstate"

gcloud projects describe "$project" --format='yaml(projectId,lifecycleState,labels)'
gcloud services list --enabled --format='value(config.name)'
account=$(gcloud billing projects describe "$project" --format='value(billingAccountName)')
gcloud billing projects describe "$project"
gcloud billing budgets list --billing-account="${account##*/}" --format=yaml
gcloud beta monitoring channels list --filter='type="email"'
```

Expect an active Firebase project, billing enabled, and a monthly USD 5
budget. Match the channel resource name in the budget to the email channel.

```bash
gcloud storage buckets describe "$bucket"
gcloud storage buckets get-iam-policy "$bucket"
gcloud storage ls --recursive "$bucket"
terraform -chdir=infra/bootstrap state list
terraform -chdir=infra/billing state list
terraform -chdir=infra/environments/dev state list
```

Look for versioning, uniform access and public access prevention. All three roots
should have a default.tfstate object. A temporary lock object during an
apply is normal. Avoid printing raw state because it can contain secrets.

```bash
gcloud firestore databases describe --database='(default)'
gcloud firestore fields ttls list
gcloud firestore indexes fields list --collection-group=game_results --format=yaml
gcloud firestore operations list --format='table(metadata.field,metadata.state,done)'
curl -sS -o /dev/null -w 'Anonymous read HTTP %{http_code}\n' \
  "https://firestore.googleapis.com/v1/projects/$project/databases/(default)/documents/game_results/access-check"
```

Expect Native Mode in asia-northeast3 with deletion protection, ACTIVE TTL
on expires_at, exemptions on expires_at and category_results, and HTTP 403.
The duration comes from the API when it writes expires_at.

```bash
identity="sadari-api@$project.iam.gserviceaccount.com"
gcloud iam service-accounts describe "$identity"
gcloud iam roles describe sadariGameResults --project="$project"
gcloud projects get-iam-policy "$project" --flatten='bindings[]' \
  --filter="bindings.members:serviceAccount:$identity" --format='yaml(bindings)'
gcloud artifacts repositories describe sadari-api --location=asia-northeast3
```

Expect create and get permissions scoped to the default database, and a
Docker repository in Seoul. Once all applies finish, check for drift using
the three plan commands above. All should report no changes.

See [development observability](observability.md) for rollout, dashboard thresholds and log queries.
