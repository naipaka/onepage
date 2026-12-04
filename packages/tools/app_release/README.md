# app_release

Prepares a release of the app and submits it to the App Store and Google Play, without fastlane.

## Features

- Raises the version in `pubspec.yaml` and writes the release notes of both stores in the layout of fastlane's metadata folder
- Builds the iOS app without signing, signs it at the export with cloud signing, checks its entitlements, uploads it, and submits it for review
- Builds the Android App Bundle and releases it on the production track of Google Play, which sends it for review
- Checks the state of each store first, so running it again after a failure continues from the step that failed

## Getting Started

Run it from the root of the repository:

```shell
fvm dart run app_release <command>
```

The release notes are in `packages/app/metadata`:

```text
metadata/
  <App Store locale>/
    release_notes.txt          The notes of the version being released
    default_release_notes.txt  The notes of a version given no notes
  android/<Google Play locale>/changelogs/
    <build number>.txt         The notes of each build
    default.txt                The notes of a version given no notes
```

## Usage

```shell
# Raise the version to 1.12.0 and the build number by one, and write the notes.
# Without notes, the version keeps its notes, and a new version gets the default notes.
fvm dart run app_release prepare --version 1.12.0 --notes-ja '・検索\n・写真' --notes-en '- Search\n- Photos'

# Build the iOS app and submit it for review.
APP_STORE_CONNECT_API_KEY_PATH=AuthKey.p8 \
APP_STORE_CONNECT_API_KEY_ID=<key ID> \
APP_STORE_CONNECT_API_ISSUER_ID=<issuer ID> \
fvm dart run app_release ios

# Build the Android app and submit it for review.
GOOGLE_PLAY_SERVICE_ACCOUNT_KEY_PATH=service-account.json \
fvm dart run app_release android
```

The iOS app is released as soon as it is approved. To release it by hand, change `releaseType` in `lib/src/ios/app_store_submitter.dart` to `MANUAL`. The Android app is published as soon as it is approved, unless managed publishing is on in Play Console.
