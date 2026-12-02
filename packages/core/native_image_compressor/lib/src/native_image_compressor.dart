import 'package:flutter/services.dart';
import 'package:meta/meta.dart';

import 'image_compress_exception.dart';
import 'messages.g.dart';
import 'size_limit.dart';

/// {@template native_image_compressor.NativeImageCompressor}
/// Compresses image files with the platform's own image codecs.
///
/// Large images are decoded at the reduced size, so they take less time and
/// memory. The orientation is applied to the pixels, and metadata such as the
/// location is not kept.
///
/// Calls can run at the same time. The caller decides how many.
/// {@endtemplate}
class NativeImageCompressor {
  /// {@macro native_image_compressor.NativeImageCompressor}
  new() : _hostApiForTesting = null;

  /// Creates a [NativeImageCompressor] that calls [hostApi] instead of the
  /// platform.
  @visibleForTesting
  new forTesting(NativeImageCompressorHostApi hostApi)
    : _hostApiForTesting = hostApi;

  final NativeImageCompressorHostApi? _hostApiForTesting;

  late final NativeImageCompressorHostApi _hostApi =
      _hostApiForTesting ??
      NativeImageCompressorHostApi.createWithNativeInteropApi();

  /// Returns the image at [path] in [format], scaled down to fit [limit].
  ///
  /// [quality] ranges from 0 to 100 and applies to [ImageFormat.jpeg] only.
  ///
  /// Throws [ImageCompressException] if the image cannot be read or written.
  Future<Uint8List> compress(
    String path, {
    SizeLimit? limit,
    ImageFormat format = ImageFormat.jpeg,
    int quality = 90,
  }) async {
    assert(quality >= 0 && quality <= 100, 'quality must be 0 to 100');
    try {
      final ImageSize(:width, :height) = await _hostApi.size(path);
      final (targetWidth, targetHeight) =
          limit?.fit(width, height) ?? (width, height);
      return await _hostApi.compress(
        path,
        targetWidth,
        targetHeight,
        format,
        quality,
      );
    } on PlatformException catch (e) {
      throw ImageCompressException(e.message ?? e.code);
    }
  }
}
