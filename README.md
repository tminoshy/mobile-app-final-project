# Finance Tracker

An Android Flutter app for offline personal income/expenses, categories, monthly budget buckets, and reports. Account sync, shared group expenses, repayments, and invitations require a separate Spring Boot API. Choose **Start as Guest** to use personal tracking without a server.

The implementation follows [PLAN.md](PLAN.md) and the [design references](design/DESIGN.md). Only Android platform scaffolding is included; this repository is not configured as a web, iOS, or desktop app.

## Monthly expenses and currencies

- Currency choices for personal entries and buckets are remembered in a device-local registry and preserved across sync and reconciliation. A second device sees USD for personal records created elsewhere because this backend does not persist their currency. The one-time migration preserves currencies still present locally; currencies already overwritten as USD cannot be recovered. Signing out clears the registry.
- Group currencies are shared using a `[ft:currency=CODE]` marker in the server-stored description; the app hides this marker. Existing groups without a marker fall back to USD. Keep the marker when editing descriptions outside this app.
- Choose the default currency in Account. Home and Reports remember their shared viewing currency; totals never convert between currencies.
- Personal entries and budget buckets support VND, USD, EUR, GBP, JPY, KRW, SGD, AUD, CAD, and THB. New forms default to VND; existing records without a currency retain USD. Home and Reports total only the selected currency, with no exchange conversion.
- Choose a currency when creating a group. Its expenses, balances, corrections, and repayments use that currency; existing groups keep their currency.
- Enable **Repeat every month** when adding a personal/shared expense. Use **Monthly expenses** in the main toolbar (or **Monthly group expenses** inside a group) to inspect, pause, resume, retry, or delete schedules. Short months use their last day and subsequent months restore the original day.
- Schedules are stored in this device's SQLite settings and cleared on sign-out. Opening/resuming the app or leaving it open generates due and missed months; there is no closed-app scheduler. Resuming a paused schedule starts from the next upcoming occurrence.
- Group schedules require a signed-in connection and use the existing expense endpoint with persisted idempotency keys. Set up each shared schedule on one device only. The external API must accept the selected currency and preserve currency in personal-share sync records. Group currencies use the shared description marker described above; recurring schedules remain device-local.

## Prerequisites

- **Flutter 3.47.2 stable / Dart 3.13.2** is the toolchain used for the checks below. Use it to reproduce the checked-in dependency lockfile.
- Android Studio or the Android command-line tools, a compatible JDK (17 or newer), Android SDK Platform 36, build tools, platform tools, and NDK 28.2.13676358. Flutter/Gradle may download missing components.
- An Android emulator or USB-debugging-enabled Android phone (Android 7.0 / API 24 or newer).
- Writable Flutter SDK, Pub cache, and Gradle cache directories. Initial setup needs access to pub.dev, GitHub (including SQLite native assets), and Android/Gradle artifact repositories.
- Optional backend: Git, Docker Engine, Docker Compose, and curl.

Check your local installation and accept Android SDK licenses:

```sh
flutter --version
flutter doctor -v
flutter doctor --android-licenses
flutter devices
```

Resolve Android toolchain/device errors before trying to launch the app.

## Install dependencies

Run commands from the repository root:

```sh
flutter pub get
```

If the locked packages are already cached, the verified offline alternative is:

```sh
flutter pub get --offline
```

Keep `pubspec.lock` for reproducible application dependencies. There is no code-generation step or `build_runner` requirement. Inter fonts are bundled locally.

## Run on Android

Start an emulator in Android Studio or connect a phone, then run:

```sh
flutter run --no-pub --dart-define=API_BASE_URL=http://10.0.2.2:8080
```

`10.0.2.2` is the Android emulator's address for the host machine. The API URL is a compile-time setting; restart/rebuild after changing it. Guest mode works even when this URL is unreachable. On the welcome screen, select **Start as Guest**, use **Add entry**, and check the result in **History**.

For a USB-connected phone with the API running on your development machine:

```sh
adb reverse tcp:8080 tcp:8080
flutter run --no-pub --dart-define=API_BASE_URL=http://localhost:8080
```

When several devices are connected, add `-d <device-id>` using an ID from `flutter devices`. Debug/profile builds permit local HTTP; release builds require HTTPS.

## Test and analyze

The normal project check installs dependencies, checks formatting, analyzes Dart, runs all Flutter tests and the standalone domain suite, then builds a debug APK:

```sh
./tool/check.sh
```

Use `./tool/check.sh --offline` when the Pub packages are cached (Android/native build artifacts must also be available). Individual checks are:

```sh
dart format --output=none --set-exit-if-changed lib test tool
flutter analyze --no-pub
flutter test --no-pub
dart tool/self_test.dart
```

The standalone script runs **77 domain/workspace/sync/recovery assertions** without third-party dependencies. The 29 Flutter tests cover those assertions, SQLite persistence/reopening/reset, offline guest flows, currency preservation across sync/reconciliation, group currency metadata, account isolation, current-month bucket backfill, category reassignment, recurring schedules, repayment errors, and notification thresholds.

On **Linux x64**, if `flutter test` cannot bind its localhost control socket, run the same six suites directly in Flutter's headless engine:

```sh
./tool/test_headless.sh
```

Run `flutter pub get` first. The fallback builds a test bundle and needs the SDK's Linux `flutter_tester` artifact and SQLite native library (downloaded on the first build unless cached). It returns a nonzero status on compilation, runtime, or reported test failure. It tests Flutter widgets and SQLite, but does not exercise Android plugins on a device.

## Build

After installing dependencies, build the Android debug APK:

```sh
flutter build apk --debug --no-pub
```

Expected output: `build/app/outputs/flutter-apk/app-debug.apk`.

For a release demo, replace the example URL with your reachable HTTPS API:

```sh
flutter build apk --release --no-pub --dart-define=API_BASE_URL=https://your-api.example.com
```

Expected output: `build/app/outputs/flutter-apk/app-release.apk`. Release currently uses the debug signing key; configure release signing before distributing the app.

For a Dart/assets compilation check on Linux x64, without Android packaging:

```sh
flutter build bundle --debug --no-pub --target-platform=linux-x64 --asset-dir=build/app_bundle_check
```

This produces `build/app_bundle_check/kernel_blob.bin` and bundled assets. It is not an installable APK or desktop application.

## Run with real demo users and data

Start Docker, then run this command from the project root:

```sh
./tool/run_demo.sh
```

The command fetches backend revision `34418e8` if missing, builds its Gradle application, starts PostgreSQL and the API at `http://localhost:8081`, waits for health, then inserts fixtures through the public APIs. It runs the seeder on every invocation. Personal fixture IDs are reused, and groups/shared fixtures are matched by their demo names, so normal reruns do not duplicate records. Keep demo group and expense names unchanged if you plan to rerun the seed. Set `BACKEND_PORT=8082 ./tool/run_demo.sh` to choose another host port. The default Compose project is `finance-tracker-demo`; data persists in its `finance_db` volume.

| User | Email | Default password |
| --- | --- | --- |
| Minh Demo | `minh@example.test` | `Demo12345!` |
| Lan Demo | `lan@example.test` | `Demo12345!` |
| Huy Demo | `huy@example.test` | `Demo12345!` |

Each user has ten personal entries across the current and previous month and two budget buckets. All three join **[Demo] Nha chung** and **[Demo] Du lich**, with four shared expenses, derived personal shares, and one confirmed repayment. The upstream Alice/Bob/Cara accounts contain placeholder password hashes; use the accounts above.

This backend revision returns **USD** in currency fields. The seed uses USD; the app preserves personal currencies on this device and shares group currency through its description marker. Rent, internet and software are sample expense records; monthly schedules remain device-local and can be configured in the app.

Launch the app and log in with one of the accounts above. Select **Use online data** when prompted:

```sh
flutter run --dart-define=API_BASE_URL=http://10.0.2.2:8081
```

Select **USD** in Home and Reports to see the server sample totals.

To rerun only the insert against an already running local API (requires Python 3):

```sh
python3 tool/seed_demo.py
```

Verify real logins, sample content, split totals, and a duplicate-free rerun with:

```sh
python3 tool/test_demo.py
```

You can override `DEMO_PASSWORD` in `.env` for Docker or in the environment for direct Python execution. Existing accounts retain their password; keep the same value on reruns. Demo users are opt-in through `compose.demo.yaml`/`tool/run_demo.sh`; normal backend startup does not create these additional accounts.

## Optional backend

The backend is cloned into the ignored `backend/` directory. The fetch script checks out revision `34418e8` from the repository named in the plan, leaving any existing `backend/` directory untouched:

```sh
./tool/fetch_backend.sh
cp .env.example .env
docker compose -f compose.yaml -f compose.backend.yaml config --quiet
docker compose -f compose.yaml -f compose.backend.yaml up --build -d
./tool/health_check.sh
```

The stack describes PostgreSQL 16 and a Gradle/Java 21 API at `http://localhost:8080`; database data lives in a Docker volume. Edit `.env` for backend secrets. Flutter reads its API URL from `--dart-define`, not `.env`.

**Backend startup, demo seeding, and live currency sync/group/repayment checks have been verified.** The debug APK also built and launched on the Android emulator. Full multi-user UI acceptance still needs device testing. See [validation details](docs/VALIDATION.md) and the [multi-user acceptance checklist](docs/DEMO.md).

## Verification status

The current checks pass formatting, static analysis, all **29 Flutter tests**, and all **77 standalone assertions**. The debug APK built and launched on `emulator-5554` with the API at port 8081.

For an opt-in integration check against the running local backend:

```sh
dart tool/verify_currency_sync.dart
```

This creates two isolated QA accounts, verifies VND across sync and both reconciliation choices, checks cross-member group currency and shared entries, and validates repayment errors. It removes its personal entry/bucket and closes the QA group; the QA accounts retain their group history. It does not modify the demo users. See [validation details](docs/VALIDATION.md) for the current results and earlier environment limitations.
