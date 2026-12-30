# Local Firestore

Run `docker compose up --build` from the repository root. Open the
[emulator UI](http://localhost:4000/firestore) and
[API docs](http://localhost:8081/docs). Set SADARI_API_PORT to change
the host API port. The demo project needs no cloud credentials.

For a host API, start only the emulator with
`docker compose up -d --build --wait firebase`. From apis run
`FIRESTORE_EMULATOR_HOST=127.0.0.1:8080 uv run uvicorn sadari.main:app --port 8081`.
The API defaults to process memory when the variable is unset locally.

Run `docker compose down` to stop the services. Emulator data is ephemeral.
Only the API should access Firestore. The server SDK bypasses client rules,
so keep the emulator bound to loopback.

Run `FIRESTORE_EMULATOR_HOST=127.0.0.1:8080 uv run pytest` in apis
to exercise the same repository contract and HTTP routes as CI.

Cloud deployments must pair ENVIRONMENT=dev with FIRESTORE_PROJECT_ID=sadari-dev
or ENVIRONMENT=prod with FIRESTORE_PROJECT_ID=sadari-prod. Replace these
proposed project IDs in config.py when provisioning. Leave FIRESTORE_EMULATOR_HOST
unset and grant the API runtime identity Firestore access via Application
Default Credentials. Keep service account keys out of the image.
