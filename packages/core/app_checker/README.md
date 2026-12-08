# app_checker

A Flutter package for Firebase App Check wrapper functionality.

## Features

- Activates App Check with the providers that match the build: the debug providers in debug builds, and App Attest with DeviceCheck fallback on Apple platforms and Play Integrity on Android in other builds
- Fetches an App Check token and returns whether it succeeded, how long it took, and the error when it failed

## Getting Started

Add the package to your `pubspec.yaml`:

```yaml
dependencies:
  app_checker:
    path: ../../../packages/core/app_checker
```

## Usage

```dart
import 'package:app_checker/app_checker.dart';
import 'package:firebase_core/firebase_core.dart';

Future<void> main() async {
  await Firebase.initializeApp();

  final appChecker = AppChecker();
  await appChecker.activate();

  final result = await appChecker.fetchToken();
  switch (result) {
    case AppCheckTokenFetchSucceeded(:final elapsed):
      print('Fetched a token in ${elapsed.inMilliseconds} ms');
    case AppCheckTokenFetchFailed(:final error):
      print('Failed to fetch a token: $error');
  }
}
```
