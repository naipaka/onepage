import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:native_image_compressor/native_image_compressor.dart';
import 'package:photo_storage/photo_storage.dart';

class _FakeCompressor extends Fake implements NativeImageCompressor {
  final encoded = Uint8List.fromList([0xFF, 0xD8]);
  String? path;
  SizeLimit? limit;
  ImageFormat? format;
  int? quality;
  ImageCompressException? error;

  @override
  Future<Uint8List> compress(
    String path, {
    SizeLimit? limit,
    ImageFormat format = ImageFormat.jpeg,
    int quality = 90,
  }) async {
    this.path = path;
    this.limit = limit;
    this.format = format;
    this.quality = quality;
    if (error case final error?) {
      throw error;
    }
    return encoded;
  }
}

void main() {
  group('encode', () {
    late _FakeCompressor compressor;
    late PhotoEncoder encoder;

    setUp(() {
      compressor = _FakeCompressor();
      encoder = PhotoEncoder(compressor);
    });

    test('returns a JPEG at the configured quality', () async {
      final result = await encoder.encode('photo.heic');

      expect(result, compressor.encoded);
      expect(compressor.path, 'photo.heic');
      expect(compressor.format, ImageFormat.jpeg);
      expect(compressor.quality, PhotoEncoder.quality);
    });

    test('limits the number of pixels', () async {
      await encoder.encode('photo.heic');

      expect(
        compressor.limit,
        isA<PixelSizeLimit>().having(
          (limit) => limit.maxPixels,
          'maxPixels',
          PhotoEncoder.maxPixels,
        ),
      );
    });

    test('fails when the photo cannot be read', () async {
      compressor.error = const ImageCompressException('Cannot read');

      await expectLater(
        encoder.encode('broken.jpg'),
        throwsA(isA<ImageCompressException>()),
      );
    });
  });
}
