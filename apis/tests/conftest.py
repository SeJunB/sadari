"""Never run repository or API tests against cloud projects."""

import os

os.environ["ENVIRONMENT"] = "local"
os.environ["FIRESTORE_PROJECT_ID"] = "demo-sadari"
