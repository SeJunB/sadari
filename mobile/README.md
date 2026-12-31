# 사다리 게임

## Platforms

Android is the only native release target. Run `flutter devices` and then
`flutter run -d <android-device-id>` from this directory to test on Android.
Flutter web is for development previews. In production, FastAPI serves shared
result pages directly so recipients can open links in any mobile browser.

## Try the designs

Run these commands from `mobile/`. For an editable standalone preview, use
`flutter pub get` and `flutter run -d chrome`. Press `r` to hot reload after edits.

- **사다리 타기** opens a blank participant editor. **빠른 시작** loads eight sample participants.
- Edit names in place. Both editors check for blank and duplicate names. The mint card is an estimate. When teams cannot be even, assignment randomly selects the teams that get an extra member.
- **결과 공유하기** shares a link when configured, or a text roster in standalone mode.
- **참가자 목록 저장하기** saves names under a label on the device. Tap **참가자 목록** on the home screen to load or delete a list. Local preferences are separate per browser origin or app installation.

## Try sharing with the backend

Run `sh tool/preview.sh` with Flutter and uv installed. This builds the web app and serves it alongside FastAPI at http://127.0.0.1:8081. Rebuild to see code changes. Open a shared link in another browser on this computer. The link uses `/game-results/{uuid}`. Anyone with access to the server and link can see names. Results expire when this local API process stops.

For a connected build, pass `--dart-define=SADARI_API=https://api.example.com` and
`--dart-define=SADARI_SITE=https://example.com` to Flutter, replacing both origins without trailing slashes. Route `/game-results/*` and `/result-assets/*` to FastAPI on that site. The site defaults to the API origin. Cross-origin web builds require a backend that permits the web origin. With no API configured the app makes assignments locally. A failed API request never triggers a second, local assignment.

## Flutter lab

1. Start in [main.dart](lib/main.dart). Find the two ways to open [ParticipantsPage](lib/participants_page.dart). What changes when the quick-start action passes initial names?
2. Trace a name from the controller through `next()` and [GameResult.create](lib/game.dart) to [ResultsPage](lib/results.dart). Why does the result receive the original list as well as the shuffled teams?
3. The duplicate exercise is now implemented. Run `flutter test exercises/duplicates_test.dart`. Predict which fields show errors when the second name contains surrounding spaces, then try it.
4. Exercise: add a widget test that removes the middle participant and verifies that the other names stay in order. Use [the existing tests](test/participants_page_test.dart) as a guide.

Run `flutter analyze` and `flutter test` before submitting changes.
