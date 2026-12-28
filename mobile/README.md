# Local Review Map mobile app

Flutter app for Android and iOS. Requires Flutter 3.50 and the API from the [root README](../README.md).

```sh
flutter pub get
flutter run --dart-define-from-file=config/dev.json
```

`config/dev.json` points to `10.0.2.2`, which is the host machine as seen from the Android emulator. On a physical device, run `adb reverse tcp:3000 tcp:3000` and pass `--dart-define=API_BASE_URL=http://localhost:3000/api/v1` instead.

| Command | Purpose |
|---|---|
| `flutter analyze` | Static analysis |
| `flutter test` | Unit and widget tests |
| `dart format lib test` | Format |

If Windows Smart App Control blocks `flutter_tester.exe`, run the analysis and tests in Docker instead. The first build downloads about 1.5 GB and the image takes about 6 GB; later builds reuse it. Run from `mobile/`:

```sh
docker build -f Dockerfile.test -t local-review-map-mobile-test .
docker run --rm local-review-map-mobile-test
```

With the API running, this checks the app's data layer against it:

```sh
docker run --rm --network local-review-map_default local-review-map-mobile-test \
  flutter test test/contract \
  --dart-define=CONTRACT_API_URL=http://backend:3000/api/v1 \
  --dart-define=CONTRACT_MAIL_URL=http://mail:8025
```

User-facing text lives in `lib/l10n/app_vi.arb`; run `flutter gen-l10n` after changing it.
