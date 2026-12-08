![Pub Version](https://img.shields.io/badge/dynamic/yaml?color=blue&label=release&query=version&url=https://raw.githubusercontent.com/naipaka/onepage/main/packages/app/pubspec.yaml)
[![LICENSE](https://img.shields.io/badge/license-MIT-blue.svg)](./LICENSE)
[![Flutter app code check](https://github.com/naipaka/onepage/actions/workflows/flutter-app-code-check.yml/badge.svg)](https://github.com/naipaka/onepage/actions/workflows/flutter-app-code-check.yml)
[![melos](https://img.shields.io/badge/maintained%20with-melos-f700ff.svg?style=flat-square)](https://github.com/invertase/melos)
[![codecov](https://codecov.io/gh/naipaka/onepage/graph/badge.svg?token=VSKGRHHHYW)](https://codecov.io/gh/naipaka/onepage)

<img src="./docs/icon.png" alt="One Page" width="200px" height="200px">

[<img src="./docs/appstore-badge.png" height="50">](https://apps.apple.com/app/id6738889085)
[<img src="./docs/google-play-badge.png" height="50">](https://play.google.com/store/apps/details?id=com.naipaka.onepage)

# One Page

One Page is a Flutter diary app to write down your day quickly and look back with infinite scroll.
Every day has its own space on a single page, so you write right where the day is and scroll back through the past.

![screenshot](./docs/store-en.png)

## Features

- Search your entries by keyword
- Attach one photo a day from your photo library
- Get reminders to write, at up to three times a day
- Back up to a file you can keep anywhere, such as iCloud or Google Drive, and restore from it
- Export your entries as PDF, CSV, or Markdown
- Available in English and Japanese
- No ads
- Your entries are stored on your device

## Packages overview

This project is divided into packages by feature, and package boundaries keep the features independent of each other.
See [Architecture](./docs/architecture.md) for why the project is structured this way and what it gives us.
Packages under `packages/features` depend only on packages under `packages/core` and must not depend on each other.
Except for `provider_utils`, these packages do not use Riverpod; their classes take what they need as constructor arguments.
The app package wraps them in providers under `packages/app/lib/adapters` and combines features in its pages.

The dependency graph below is updated automatically: a GitHub Actions workflow opens a pull request whenever the dependencies change on `main`.

![dependency_graph](./docs/dependency_graph.svg)

### App

| Package | Description |
|---|---|
| [app (onepage)](packages/app) | Entry point of the application |

### Core

| Package | Description |
|---|---|
| [anchor_list_view](packages/core/anchor_list_view) | List view that scrolls to any item by index and keeps the visible item in place when items are added before it |
| [app_checker](packages/core/app_checker) | Firebase App Check |
| [configurator](packages/core/configurator) | Firebase Remote Config |
| [db_client](packages/core/db_client) | Database client built on Drift |
| [device_photos](packages/core/device_photos) | Reading photos saved on the device by their stored IDs |
| [i18n](packages/core/i18n) | Translations for all texts in the app |
| [native_image_compressor](packages/core/native_image_compressor) | Compressing image files with the platform's own image codecs |
| [notification_client](packages/core/notification_client) | Local notifications for diary reminders, scheduled with time zones |
| [photo_client](packages/core/photo_client) | Picking photos with the system picker and viewing them |
| [photo_storage](packages/core/photo_storage) | Compressing diary photos and storing them in app storage |
| [prefs_client](packages/core/prefs_client) | Type-safe wrapper around SharedPreferences |
| [provider_utils](packages/core/provider_utils) | Utilities for Riverpod |
| [store_review](packages/core/store_review) | Asking for a review with the review dialog of the store |
| [theme](packages/core/theme) | `ThemeData` and other appearance settings |
| [tracker](packages/core/tracker) | Analytics events and crash reporting |
| [utils](packages/core/utils) | Utility functions |
| [widgets](packages/core/widgets) | Generic widgets |

### Features

| Package | Description |
|---|---|
| [backup](packages/features/backup) | Backup and restore |
| [diary](packages/features/diary) | Reading, writing, and searching diary entries, and the diary widgets |
| [exporter](packages/features/exporter) | Export to CSV, PDF, and Markdown |
| [haptics](packages/features/haptics) | Haptic feedback that can be turned on and off in settings |
| [in_app_reviewer](packages/features/in_app_reviewer) | In-app review requests |
| [photo_recovery](packages/features/photo_recovery) | Recovering photos of diaries saved before they were stored in app storage |
| [scroll_calendar](packages/features/scroll_calendar) | Scrollable calendar |
| [update_requester](packages/features/update_requester) | Asking users to update when Remote Config requires a newer version |

### Tools

Packages under `packages/tools` support development, and no package depends on them.

| Package | Description |
|---|---|
| [app_release](packages/tools/app_release) | Prepares a release of the app and submits it to the App Store and Google Play |
| [one_page_lints](packages/tools/one_page_lints) | Analyzer plugin with the project's own lint rules, fixes, and assists |

## How to start development

```shell
make
```

The `make` command installs FVM with Homebrew, installs the Flutter version pinned in `.fvmrc`, activates Melos and the FlutterFire CLI, and runs `dart pub get` for the workspace.

### Firebase integration
The app uses Firebase Analytics, App Check, Crashlytics, and Remote Config.
Create your own Firebase projects for development and production.
The FlutterFire CLI requires the [Firebase CLI](https://firebase.google.com/docs/cli) and `firebase login`.

Run the following commands in `packages/app` and select your project.

#### Development environment
```shell
flutterfire configure --out=lib/environment/src/firebase_options_dev.dart --platforms=android,ios --ios-bundle-id=com.naipaka.onepage.dev --android-package-name=com.naipaka.onepage.dev
```

Move the generated files:
- `ios/Runner/GoogleService-Info.plist` and `ios/firebase_app_id_file.json` to `ios/dev/`
- `android/app/google-services.json` to `android/app/src/dev/`

#### Production environment
```shell
flutterfire configure --out=lib/environment/src/firebase_options_prod.dart --platforms=android,ios --ios-bundle-id=com.naipaka.onepage --android-package-name=com.naipaka.onepage
```

Move the generated files:
- `ios/Runner/GoogleService-Info.plist` and `ios/firebase_app_id_file.json` to `ios/prod/`
- `android/app/google-services.json` to `android/app/src/prod/`

#### App Check
Release and profile builds attest the app with Play Integrity on Android, and with App Attest on iOS, which falls back to DeviceCheck where App Attest is not supported.
Debug builds use the debug providers, which send a debug token registered in the Firebase project.

Create a debug token for each Firebase app with the Firebase CLI:

```shell
firebase appcheck:debugtokens:create --app {app_id} --display-name {name}
```

Use the `appId` values in the generated Firebase options as `{app_id}`.
The CLI registers the token and saves it in `~/.config/configstore/firebase-appcheck.json`, where the SDKs find it:
- The iOS Simulator reads the token from the file on the Mac.
- The google-services Gradle plugin puts the token into Android debug builds.

A debug build on an iPhone creates its own token and prints it in the Xcode console with a `firebase appcheck:debugtokens:create` command that registers it.

The file holds secrets. Do not commit it or a debug token to the repository.

In CI, create the debug tokens with `--no-save-local` and keep them in a CI secret.
Before building, write them to `~/.config/configstore/firebase-appcheck.json` in the same format as the CLI:

```json
{
  "tokens": {
    "{app_id}": "{debug_token}"
  }
}
```

### Environment variables
In `packages/app/dart_defines`, copy `dev.env.default` to `dev.env` and `prod.env.default` to `prod.env`, then fill in the values.

## How to create a new package

Create a package under `packages/core` or `packages/features`:

```shell
fvm flutter create -t package packages/features/{package_name} --project-name {package_name}
```

A development tool that does not use Flutter goes under `packages/tools`, created with `fvm dart create -t package packages/tools/{package_name}`.

Then:
- Replace the generated `LICENSE` with a symbolic link to the root one: `ln -sf ../../../LICENSE packages/features/{package_name}/LICENSE`.
- Rewrite the generated `README.md` to describe the package, and add the package to the tables above.
- Add the package path to `workspace` in the root `pubspec.yaml`, and add `resolution: workspace` to the package's `pubspec.yaml`.
- Copy `dev_dependencies` and `analysis_options.yaml` from an existing package such as `packages/features/haptics`.

In Claude Code, the `create-package` skill runs these steps.

## How to run tests

```shell
fvm dart run melos run test
```

It runs every package's tests, including the golden tests. The Flutter packages run with `flutter test` and the Dart packages with `dart test`.

The golden tests draw text with Noto Sans JP, which is in `packages/app/test/golden/fonts` with its license, and take each page in English and Japanese. If you change the UI, update the golden images with the following command:

```shell
fvm dart run melos run golden:update
```

CI runs the golden tests and the `device_photos` tests on macOS, and the other tests on Ubuntu.

## How to generate code

build_runner generates the code for Riverpod, Drift, and the other generators:

```shell
fvm dart run melos run gen
```

or, to keep generating code while you edit:

```shell
fvm dart run melos run gen:watch
```

slang generates the translations from the YAML files in `packages/core/i18n/lib/src/i18n`:

```shell
fvm dart run melos run slang
```

or, to keep generating them while you edit:

```shell
fvm dart run melos run slang:watch
```

Generated files are committed to the repository, so commit them together with your changes.

## How to migrate the database

The database is defined with Drift in `packages/core/db_client`, and migrations are written step by step.
When you change a table:

1. Increase `schemaVersion` in `packages/core/db_client/lib/src/db_client.dart`.
2. Run `fvm dart run melos run drift:migrations` to save the new schema under `drift_schemas` and generate the migration steps and test helpers.
3. Write the migration for the new version in `migration`.
4. Run the tests in `packages/core/db_client`. `test/drift/onepage/migration_test.dart` checks the migration from every past schema version.

See the Drift documentation for details:
- https://drift.simonbinder.eu/migrations
- https://drift.simonbinder.eu/migrations/step_by_step/

## How to release

1. Run the **Create release pull request** workflow. Give it the new version, the stores to submit to (`all`, `ios`, or `android`), and the release notes in Japanese and English, which a new version needs. It raises the build number, writes the notes under `packages/app/metadata`, and opens a pull request from `release/x.y.z`, `release/ios/x.y.z`, or `release/android/x.y.z`.
2. Check the notes in the pull request, edit them there if needed, and merge it.
3. The **Release iOS app** and **Release Android app** workflows build the app and submit it to the App Store and Google Play for review. When a step fails, re-run the job: it continues from the step that failed.
4. The **Create release tag** workflow tags the build as `x.y.z+n` and creates the GitHub release of the version, or moves it to the new build.

When a release fails because of the workflows or `app_release`, re-running the job runs the same code again. Fix the code on `main` instead, and run **Release iOS app** and **Release Android app** by hand on `main`. They submit the version in `packages/app/pubspec.yaml` and skip what the stores already have. Then run **Create release tag** by hand on `main` if the build has no tag.

The GitHub release lists the pull requests under headings by the type in their titles, such as `feat` and `fix`. The **Label pull request type** workflow labels each pull request with that type, and `.github/release.yml` sorts the labels into the headings.

When one store rejects a version, run the workflow again for that store only, without a new version. The build number goes up, and the version keeps its notes.

The workflows need these repository secrets:

| Secret | Content |
|---|---|
| `PROD_ENV` | `packages/app/dart_defines/prod.env` |
| `FIREBASE_OPTIONS_PROD_BASE64` | `packages/app/lib/environment/src/firebase_options_prod.dart`, in Base64 |
| `IOS_GOOGLE_SERVICE_INFO_PLIST_PROD` | `packages/app/ios/prod/GoogleService-Info.plist` |
| `IOS_FIREBASE_APP_ID_FILE_JSON_PROD` | `packages/app/ios/prod/firebase_app_id_file.json` |
| `IOS_FIREBASE_JSON_PROD` | `packages/app/ios/prod/firebase.json` |
| `ANDROID_GOOGLE_SERVICES_JSON_PROD` | `packages/app/android/app/src/prod/google-services.json` |
| `ANDROID_UPLOAD_KEYSTORE_BASE64` | `packages/app/android/app/upload-keystore.jks`, in Base64 |
| `ANDROID_KEY_PROPERTIES` | `packages/app/android/key.properties` |
| `APP_STORE_CONNECT_API_KEY` | The `.p8` file of an App Store Connect API key with the Admin role, which cloud signing needs |
| `APP_STORE_CONNECT_API_KEY_ID` | The ID of that key |
| `APP_STORE_CONNECT_API_ISSUER_ID` | The issuer ID of that key |
| `GOOGLE_PLAY_SERVICE_ACCOUNT_KEY` | The JSON key of a service account invited in Play Console with the permission to release the app to production |
