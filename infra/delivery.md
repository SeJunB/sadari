# Development delivery

## Pull requests

API, Flutter and Terraform checks run without Google credentials. The Terraform
job formats and validates all three roots with backend access disabled. Require
the **Terraform checks** status on main after the workflow first runs.
Treat changes to workflows, ci/, Terraform, and dependencies as privileged.
Keep direct pushes to main disabled.

## Application releases

A push to main touching apis/, mobile/, ci/ or the deployment workflow builds
Flutter web and FastAPI together. The image gets a commit SHA tag in Artifact
Registry. Cloud Run deploys its immutable digest without traffic. A temporary
revision URL must show Google sign-in and block anonymous API, docs, results
and Flutter requests. Only then does the workflow send all traffic to it.

The workflow records the previous and candidate revisions in the run summary.
If the Firebase Hosting check fails after promotion, it sends traffic back to
the previous revision. A failed candidate gets no normal traffic. Inspect the
run log after cancellations or Cloud Run errors. Smoke tests cover anonymous
access only. Verify owner sign-in and game creation separately.

To restore a revision, select **Actions → Deploy development → Run workflow**
on main and enter a revision such as `sadari-api-00002-9tw` in
`rollback_revision`. Use the revision from the previous successful deployment.
The same checks run before and after promotion. Leaving the input blank
rebuilds current main. A rollback changes traffic only. Revert the offending
code before the next deployment. Application deployments and infrastructure
applies share a concurrency group. Check for superseded pending runs.

## Infrastructure changes

Only the repository owner can dispatch the privileged workflows on main.
Plans read the development state without taking its write lock. The owner email
and OAuth client ID are read from the existing Cloud Run resource in state.
Use local Terraform for initial provisioning or changes to those two inputs.

1. Review all Terraform code and dependencies at the exact commit. A plan
   can execute code with access to private development state. Never dispatch
   it against untrusted code. For a preview, run **Plan development
   infrastructure** on main with the owner-authored internal PR number and
   its full head SHA. Forks and other authors are excluded.
2. After merge, run the same plan workflow on main with the full main SHA
   and the PR field empty. Review the resource actions and the code diff.
   For a detailed plan run Terraform locally. Avoid sharing state or saved
   plans in public GitHub logs.
3. To approve, manually run **Apply development infrastructure** on main
   with the reviewed main SHA and its exact approval fingerprint. The job
   recomputes the plan, checks the fingerprint, and applies that saved plan.
   If HEAD, the actions or their values change, review again. No PR can
   apply. The owner dispatch is the approval. GitHub environment protection
   rules can add another reviewer.

## Trust and state

Google trusts GitHub OIDC for repository ID 1514664133 and owner ID 59495079,
main and the exact workflow filenames in bootstrap/github.tf. Renaming a
workflow requires updating that trust. No cloud key goes into GitHub.
The deployer can publish to sadari-api, update that service and act as its
runtime account. It has no Terraform state access. The plan identity can read
development state. The apply identity can write it and manage the configured
Cloud Run, Hosting, rules and index changes. IAM changes, API enablement,
billing, bootstrap and unsupported changes stay with the local owner.

Both Terraform identities can list bucket object names for workspace
discovery. Their object access is restricted to environments/dev-ci/.
The former environments/dev/ path contains historical versions with billing
details and remains owner-only. Use the current backend definitions.
Never apply from an old checkout. Production and native app distribution
are outside these workflows.
