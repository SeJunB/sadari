import os
import subprocess
import tempfile
import unittest
from pathlib import Path

from terraform_dev import review


class DeploymentTest(unittest.TestCase):
    def simulate(self, fail="", rollback="", target="dev"):
        with tempfile.TemporaryDirectory() as directory:
            root = Path(directory)
            commands = {
                "gcloud": """
echo "$*" >> "$LOG"
if [[ $* == "run services describe"* ]]; then
  echo '{"status":{"traffic":[{"percent":100,"revisionName":"old"},{"tag":"check-42-1","revisionName":"new","url":"https://candidate"}]}}'
fi
""",
                "docker": """
if [[ $1 == inspect ]]; then echo "repo@sha256:abc"; fi
""",
                "python3": """
echo "using $1" >> "$LOG"
echo "smoke $2" >> "$LOG"
[[ $2 != "$FAIL" ]]
""",
            }
            for name, body in commands.items():
                command = root / name
                command.write_text("#!/usr/bin/env bash\n" + body)
                command.chmod(0o700)
            log = root / "log"
            result = subprocess.run(
                ["bash", str(Path(__file__).with_name("deploy.sh")), target],
                check=False,
                env=dict(
                    os.environ,
                    PATH=f"{directory}:{os.environ['PATH']}",
                    LOG=str(log),
                    FAIL=fail,
                    ROLLBACK=rollback,
                    IMAGE="repo",
                    GITHUB_SHA="abc",
                    GITHUB_RUN_ID="42",
                    GITHUB_RUN_ATTEMPT="1",
                    SITE="https://site",
                    GITHUB_STEP_SUMMARY=str(root / "summary"),
                ),
                capture_output=True,
                text=True,
            )
            self.assertEqual(result.returncode == 0, not fail, result.stderr)
            return log.read_text()

    def test_candidate_before_promotion(self):
        log = self.simulate()
        self.assertIn("--no-traffic", log)
        self.assertLess(
            log.index("smoke https://candidate"), log.index("--to-revisions=new=100")
        )
        self.assertNotIn("--to-revisions=old", log)

    def test_production_uses_public_probes_and_restores_on_failure(self):
        log = self.simulate(fail="https://site", target="prod")
        self.assertEqual(log.count("using ci/smoke_prod.py"), 2)
        self.assertIn("--to-revisions=old=100", log)

    def test_candidate_failure_leaves_traffic_alone(self):
        log = self.simulate(fail="https://candidate")
        self.assertNotIn("--to-revisions=", log)
        self.assertIn("--remove-tags=check-42-1", log)

    def test_hosting_failure_restores_previous_revision(self):
        log = self.simulate(fail="https://site")
        self.assertLess(
            log.index("--to-revisions=new=100"), log.index("--to-revisions=old=100")
        )

    def test_manual_restore_reuses_existing_revision(self):
        log = self.simulate(rollback="sadari-api-00001-abc")
        self.assertIn("--update-tags=check-42-1=sadari-api-00001-abc", log)
        self.assertNotIn("run deploy", log)


class ApprovalTest(unittest.TestCase):
    def test_approval_binds_both_revision_and_values_without_printing_values(self):
        change = {"actions": ["update"], "after": {"email": "private"}}
        plan = {"resource_changes": [{"address": "service.web", "change": change}]}
        summary, approval = review(plan, "one")
        self.assertNotIn("private", str(summary))
        self.assertNotEqual(approval, review(plan, "two")[1])
        change["after"]["email"] = "other"
        self.assertNotEqual(approval, review(plan, "one")[1])
