import 'package:pigeon/pigeon.dart';

@ConfigurePigeon(
  PigeonOptions(
    dartPackageName: 'native_image_compressor',
    appDirectory: 'example/',
    configDirectory: './',
    dartOut: 'lib/src/messages.g.dart',
    kotlinOut: 'android/src/main/kotlin/com/naipaka/native_image_compressor/Messages.g.kt',
    kotlinOptions: KotlinOptions(
      package: 'com.naipaka.native_image_compressor',
      useJni: true,
    ),
    swiftOut: 'ios/native_image_compressor/Sources/native_image_compressor/Messages.g.swift',
    swiftOptions: SwiftOptions(
      useFfi: true,
      ffiModuleName: 'native_image_compressor',
    ),
  ),
)
/// A format that `NativeImageCompressor` can write.
enum ImageFormat {
  /// JPEG, which uses the quality.
  jpeg,

  /// PNG, which ignores the quality.
  png,
}

/// The size of an image in pixels.
class ImageSize {
  ImageSize({required this.width, required this.height});

  /// The width.
  final int width;

  /// The height.
  final int height;
}

@HostApi()
abstract class NativeImageCompressorHostApi {
  /// Returns the size of the image at [path] after its orientation is applied.
  @async
  ImageSize size(String path);

  /// Returns the image at [path] in [format] at [width] by [height].
  ///
  /// [quality] ranges from 0 to 100 and applies to [ImageFormat.jpeg] only.
  @async
  Uint8List compress(
    String path,
    int width,
    int height,
    ImageFormat format,
    int quality,
  );
}
