import 'package:pigeon/pigeon.dart';

@ConfigurePigeon(
  PigeonOptions(
    dartPackageName: 'device_photos',
    appDirectory: 'example/',
    configDirectory: './',
    dartOut: 'lib/src/messages.g.dart',
    kotlinOut:
        'android/src/main/kotlin/com/naipaka/device_photos/Messages.g.kt',
    kotlinOptions: KotlinOptions(
      package: 'com.naipaka.device_photos',
      useJni: true,
    ),
  ),
)
@HostApi()
abstract class DevicePhotosHostApi {
  /// Returns the API level of Android.
  int sdkInt();

  /// Returns whether Android shows a rationale for the storage permission.
  bool shouldShowRationale();

  /// Returns the photos of [ids] that are on the device.
  @async
  List<String> availablePhotos(List<String> ids);

  /// Asks the user to allow access to the photos of [ids] that are on the
  /// device, and returns the allowed photos as documents keyed by photo ID, or
  /// null if the user declines.
  @async
  Map<String, String>? requestPhotos(List<String> ids);

  /// Copies [document] into a temporary file and returns its path.
  @async
  String copyDocument(String document);
}
