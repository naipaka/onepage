# in_app_reviewer

Asks the user to review the app when the user is eligible and the last request is old enough.

## Features

- Asks for a review only when the app decides that the user is eligible, such as after enough days with diary entries
- Asks at most once in a cooldown period, 180 days by default, counted from the last time the review flow started
- Starts the review flow of the store with the store_review package, and asks again next time when the flow does not start

## Getting Started

Add the package to your `pubspec.yaml`:

```yaml
dependencies:
  in_app_reviewer:
    path: ../../../packages/features/in_app_reviewer
```

## Usage

```dart
final reviewer = InAppReviewer(
  isEligible: true,
  prefsClient: prefsClient,
  storeReview: StoreReview(),
);

await reviewer.checkAndShowReviewIfEligible();
```
