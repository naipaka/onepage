# store_review

Asks the user to review the app with the review dialog of the store.

## Features

- Starts the in-app review flow of Google Play on Android and the App Store on iOS
- Shows the App Store dialog on the window of the Flutter view that asked for it
- Returns whether the flow started; it does not start on Android without Google Play
- Calls the platform code directly with Pigeon's native interop: JNI on Android and FFI on iOS

## Getting Started

Add the package to your `pubspec.yaml`:

```yaml
dependencies:
  store_review:
    path: ../../../packages/core/store_review
```

## Usage

```dart
final storeReview = StoreReview();

final started = await storeReview.requestReview();
```

## Code Generation

The interface between Dart and the platform code is defined in `pigeon/messages.dart`. After changing it, run from this directory:

```bash
fvm dart run pigeon --input pigeon/messages.dart
```

Pigeon runs JNIgen with the Android project of `example`, and FFIgen with the Xcode command line tools, so the generation runs on macOS with an Android SDK and a JDK.
