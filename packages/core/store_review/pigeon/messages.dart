import 'package:pigeon/pigeon.dart';

@ConfigurePigeon(
  PigeonOptions(
    dartPackageName: 'store_review',
    appDirectory: 'example/',
    configDirectory: './',
    dartOut: 'lib/src/messages.g.dart',
    kotlinOut: 'android/src/main/kotlin/com/naipaka/store_review/Messages.g.kt',
    kotlinOptions: KotlinOptions(
      package: 'com.naipaka.store_review',
      useJni: true,
    ),
    swiftOut: 'ios/store_review/Sources/store_review/Messages.g.swift',
    swiftOptions: SwiftOptions(useFfi: true, ffiModuleName: 'store_review'),
  ),
)
@HostApi()
abstract class StoreReviewHostApi {
  /// Starts the store's review flow and returns whether it started.
  @async
  bool requestReview();
}
