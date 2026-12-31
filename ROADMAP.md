# Sadari roadmap

Development runs on Firebase Hosting and Cloud Run in Seoul. The first
GitHub Actions deployment succeeded. Android is the only native release
target. Flutter web remains a development preview.

## Development operations

- [ ] Apply the monitoring IAM changes, then create the dashboard, uptime check and alerts.
- [ ] Confirm request correlation, uptime data and email delivery in development.
- [ ] Exercise the approved Terraform workflows and manual rollback on a safe development revision.

## Before public launch

- [ ] Evaluate rate limits for game creation and shared reads against observed traffic and costs.
- [x] Limit game creation payloads and roster sizes.
- [ ] Register the signed production Android app with Play Integrity and test App Check.
- [ ] Deploy and verify high traffic and 4xx alerts in production.
- [x] Restrict production API documentation and schema access.
- [ ] Review personal data collection, logging, link access and deletion timelines.
- [ ] Review and publish the privacy policy and terms using the [launch checklist](docs/production-readiness.md).
- [ ] Provision an isolated production project, billing alerts and infrastructure.
- [ ] Serve shared result pages, landing and legal pages without the Flutter web bundle.
- [ ] Replace the development login probe with production availability checks.
- [ ] Require approval for production deployments and verify shared links in mobile browsers.

## Android release

- [ ] Connect the native client to the deployed API and verify development authentication.
- [ ] Configure release signing, icons, splash screen and Google Play listing.
- [ ] Test the signed app through Google Play internal testing.
- [ ] Publish manually after release review.
