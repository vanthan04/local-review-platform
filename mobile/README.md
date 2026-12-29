# Local Review Map mobile app

Flutter app for Android and iOS. Requires Flutter 3.50 and the API from the [root README](../README.md).

```sh
flutter pub get
flutter run --dart-define-from-file=config/dev.json
```

`config/dev.json` points to `10.0.2.2`, which is the host machine as seen from the Android emulator. Photos also need the API to run with `S3_PUBLIC_ENDPOINT=http://10.0.2.2:8333`: see the root README. On a physical device, run `adb reverse tcp:3000 tcp:3000` and `adb reverse tcp:8333 tcp:8333`, then pass `--dart-define=API_BASE_URL=http://localhost:3000/api/v1` instead.

| Command | Purpose |
|---|---|
| `flutter analyze` | Static analysis |
| `flutter test` | Unit and widget tests |
| `dart format lib test` | Format |

If Windows Smart App Control blocks `flutter_tester.exe`, run the analysis and tests in Docker instead. The first build downloads about 1.5 GB and the image takes about 6 GB; later builds reuse it. Run from `mobile/`:

```sh
docker build -f Dockerfile.test -t local-review-mobile-test .
docker run --rm local-review-mobile-test
```

With the API running and the sample places added (see the main README), this checks the app's data layer against it. The containers reach the photo storage under another name, so start the API for them first, and run `docker compose up -d --wait backend` afterwards to restore the default:

```sh
S3_PUBLIC_ENDPOINT=http://storage:8333 docker compose up -d --wait backend
docker run --rm --network local-review_default local-review-mobile-test \
  flutter test test/contract \
  --dart-define=CONTRACT_API_URL=http://backend:3000/api/v1 \
  --dart-define=CONTRACT_MAIL_URL=http://mail:8025
```

The map uses MapLibre with the free OpenFreeMap style, which needs no key. To use another provider, pass its style with `--dart-define=MAP_STYLE_URL=...`. Widget tests replace the map with `test/support/fake_map.dart`, so check map changes on a device.

## Release build

Create the upload key once, keep it outside the repository, and back it up with its passwords:

```sh
keytool -genkeypair -v -keystore upload.jks -alias upload -keyalg RSA -keysize 2048 -validity 10000
```

Then create `android/key.properties`, which Git ignores, with `storeFile` (an absolute path with `/`), `storePassword`, `keyAlias` and `keyPassword`. Without this file a release build is signed with the debug key, which Google Play refuses.

Raise the build number (`+1`) in `pubspec.yaml` for every upload, and pass the public settings:

```sh
flutter build appbundle --release \
  --dart-define=API_BASE_URL=https://<domain>/api/v1 \
  --dart-define=SUPPORT_EMAIL=<public address>
```

`SUPPORT_EMAIL` is shown to users. Without it the app has no contact option.

User-facing text lives in `lib/l10n/app_vi.arb`; run `flutter gen-l10n` after changing it.
