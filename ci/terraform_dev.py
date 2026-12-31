"""Preview a trusted dev revision and require a matching plan before applying."""

import hashlib
import json
import os
import subprocess
import sys
from pathlib import Path
from tempfile import TemporaryDirectory


def inputs(state):
    # Reuse the current service configuration without copying owner details
    # into GitHub variables, public logs, or uploaded plan artifacts.
    service = next(
        resource
        for resource in state["resources"]
        if resource["type"] == "google_cloud_run_v2_service"
        and resource["name"] == "web"
    )
    container = service["instances"][0]["attributes"]["template"][0]["containers"][0]
    env = {item["name"]: item["value"] for item in container["env"]}
    return {
        "TF_VAR_owner_email": env["OWNER_EMAIL"],
        "TF_VAR_google_client_id": env["GOOGLE_CLIENT_ID"],
    }


def review(plan, revision):
    changes = [
        resource
        for resource in plan.get("resource_changes", [])
        if resource["change"]["actions"] != ["no-op"]
    ]
    summary = [
        f"{resource['address']} {'/'.join(resource['change']['actions'])}"
        for resource in changes
    ]
    data = [revision, changes, plan.get("output_changes", {})]
    fingerprint = hashlib.sha256(json.dumps(data, sort_keys=True).encode()).hexdigest()
    return summary, fingerprint


def main(mode):
    root = Path(os.environ.get("ROOT", ".")) / "infra/environments/dev"
    revision = os.environ["REVISION"]
    if mode == "apply" and revision != os.environ["GITHUB_SHA"]:
        raise SystemExit("Only the reviewed main revision can be applied")

    def terraform(*args):
        # A failed provider operation may include private values in stderr.
        result = subprocess.run(
            ["terraform", *args], cwd=root, check=False, capture_output=True
        )
        if result.returncode:
            raise SystemExit(
                f"Terraform {args[0]} failed. Inspect privately from the same revision."
            )
        return result.stdout

    with TemporaryDirectory() as tmp:
        path = str(Path(tmp) / "dev.tfplan")
        terraform("init", "-input=false", "-lockfile=readonly")
        os.environ.update(inputs(json.loads(terraform("state", "pull"))))
        lock = "-lock=false" if mode == "plan" else "-lock-timeout=2m"
        terraform("plan", "-input=false", lock, f"-out={path}")
        plan = json.loads(terraform("show", "-json", path))
        summary, fingerprint = review(plan, revision)
        print("Revision", revision)
        for line in summary:
            print(line)
        if mode == "plan":
            print("Approval fingerprint", fingerprint)
            if not summary:
                print("No resource changes")
        elif fingerprint != os.environ.get("APPROVAL"):
            raise SystemExit("Plan changed. Review a fresh main plan before applying.")
        else:
            terraform("apply", "-input=false", "-lock-timeout=2m", path)
            print("Applied reviewed development plan")


if __name__ == "__main__":
    if sys.argv[1:] not in (["plan"], ["apply"]):
        raise SystemExit("Choose plan or apply")
    main(sys.argv[1])
