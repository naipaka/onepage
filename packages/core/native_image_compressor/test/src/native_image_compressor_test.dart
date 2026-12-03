import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:native_image_compressor/native_image_compressor.dart';
import 'package:native_image_compressor/src/messages.g.dart';

typedef _Compression = ({
  String path,
  int width,
  int height,
  ImageFormat format,
  int quality,
});

class _FakeNativeInteropApi
    implements NativeImageCompressorHostApiForNativeInterop {
  final sizes = <String>[];
  final compressions = <_Compression>[];
  PlatformException? error;

  @override
  Future<ImageSize> size(String path) async {
    sizes.add(path);
    if (error case final error?) {
      throw error;
    }
    return ImageSize(width: 4032, height: 3024);
  }

  @override
  Future<Uint8List> compress(
    String path,
    int width,
    int height,
    ImageFormat format,
    int quality,
  ) async {
    compressions.add((
      path: path,
      width: width,
      height: height,
      format: format,
      quality: quality,
    ));
    return Uint8List.fromList([1, 2, 3]);
  }
}

void main() {
  group('NativeImageCompressor', () {
    late _FakeNativeInteropApi api;
    late NativeImageCompressor compressor;

    setUp(() {
      api = _FakeNativeInteropApi();
      compressor = NativeImageCompressor.forTesting(
        NativeImageCompressorHostApi(nativeInteropApi: api),
      );
    });

    test('does not look up the platform API when it is created', () {
      expect(NativeImageCompressor.new, returnsNormally);
    });

    test('compresses to the size that fits the limit', () async {
      final bytes = await compressor.compress(
        'photo.heic',
        limit: const SizeLimit.pixels(4000000),
        quality: 85,
      );

      expect(bytes, [1, 2, 3]);
      expect(api.sizes, ['photo.heic']);
      expect(api.compressions, [
        (
          path: 'photo.heic',
          width: 2309,
          height: 1732,
          format: ImageFormat.jpeg,
          quality: 85,
        ),
      ]);
    });

    test('keeps the size without a limit', () async {
      await compressor.compress('photo.png', format: ImageFormat.png);

      expect(api.compressions, [
        (
          path: 'photo.png',
          width: 4032,
          height: 3024,
          format: ImageFormat.png,
          quality: 90,
        ),
      ]);
    });

    test('throws ImageCompressException when the platform fails', () async {
      api.error = PlatformException(code: 'code', message: 'Cannot read');

      await expectLater(
        compressor.compress('broken.jpg'),
        throwsA(
          isA<ImageCompressException>().having(
            (e) => e.message,
            'message',
            'Cannot read',
          ),
        ),
      );
    });

    test('uses the error code without a message', () async {
      api.error = PlatformException(code: 'code');

      await expectLater(
        compressor.compress('broken.jpg'),
        throwsA(
          isA<ImageCompressException>().having(
            (e) => e.toString(),
            'toString',
            'ImageCompressException: code',
          ),
        ),
      );
    });
  });
}
