# U.S. Android launch review

## Access and cost

- Development requires the owner's Google session, including for legal pages. Production serves shared results and legal pages without a session. Keep the Flutter web bundle out of production.
- Treat every result URL as a secret. Anyone with the URL can read the roster. Confirm the deployed HTML and API return no-store responses, expired results return 404, and direct Firestore access is denied.
- Production disables FastAPI docs, ReDoc and OpenAPI. The game API remains callable directly.
- POST bodies over 128 KiB return 413. New games allow 200 players and 200 teams at most, with up to 64 Unicode code points per trimmed name. Review these product limits before release.
- Request limits do not bound request frequency or cloud costs. Before public traffic, review Cloud Run instance limits, billing alerts, request volume alerts and whether to enforce per-client throttling. Budget alerts do not stop spending.

## Data and publication

- Review the English drafts in apis/src/sadari/templates with SeJun Bae. Confirm the proposed 13+ audience, parental permission terms, supported languages, public email and effective date before release.
- Verify the actual processing regions, HTTPS endpoints, Android backup behavior and logging retention. Restrict access to request logs because URLs may contain result IDs. Document retention for logs and backups separately from game expiry.
- Confirm seven-day application expiry and Firestore TTL in production. Physical deletion can lag expiry. For early deletion, verify the requester's connection to the result privately, locate the single record by ID, delete the verified record and check both result endpoints return 404. Avoid copying names into support tickets.
- Test roster deletion on Android and verify the online notice before game creation. Check both legal links from an installed release and a signed-out browser. Publish the production /privacy URL in Google Play and complete Data safety based on the release build and its SDKs.

See [Google Play User Data](https://support.google.com/googleplay/android-developer/answer/10144311?hl=en) and [Firestore TTL](https://firebase.google.com/docs/firestore/ttl).

## Android App Check and traffic alarms

1. Register com.sejunb.sadari in the production Firebase project. Link the project in Play Console and register the Play app signing certificate SHA-256 in Firebase App Check. Use [Play Integrity](https://firebase.google.com/docs/app-check/android/play-integrity-provider) for the Play-distributed release. Replace the current debug signing configuration before release.
2. Set FIREBASE_ANDROID_APP_ID on the production API to the registered Firebase app ID. Use the exact same value for the Android build. Confirm the production project ID matches the API configuration. The API checks the token against that project and requires the Android app ID. Keep shared GET routes accessible without a token.
3. Supply SADARI_API and SADARI_SITE as HTTPS origins and FIREBASE_ANDROID_APP_ID, FIREBASE_API_KEY, FIREBASE_PROJECT_NUMBER and FIREBASE_PROJECT_ID as Flutter build defines from the Android Firebase configuration. Use only client configuration. Never bundle service credentials. Without the app ID the client omits the token for local testing and production creation returns 403.
4. Install from a Play internal test track. Create a game and open its link in a signed-out browser. Confirm that a valid game submission without a token gets 403. Development retains owner authentication and local testing requires no Firebase setup.
5. Provision the production equivalents of the development Cloud Run alerts and verify delivery. Total traffic above 300 requests per minute for five minutes or 4xx responses above 30 per minute for two minutes warrant investigation. Check paths, status codes, release timing and Firestore usage. A broken release can also cause widespread verification failures. Review throttling if sustained abuse occurs. App Check tokens can be reused until expiry and public reads remain unprotected by attestation.
