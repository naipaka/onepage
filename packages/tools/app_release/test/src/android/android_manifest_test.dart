import 'package:app_release/src/android/android_manifest.dart';
import 'package:app_release/src/release_exception.dart';
import 'package:test/test.dart';

import '../../helpers/manifest_bytes.dart';

void main() {
  test('reads the package of the manifest', () {
    final bytes = manifest([
      // A namespace declaration, which is skipped.
      ...lengthDelimited(1, stringField(2, androidNamespace)),
      ...stringField(3, 'manifest'),
      ...attribute('versionCode', '20', namespace: androidNamespace),
      ...attribute('package', 'com.example.app'),
      // A varint, a fixed64, and a fixed32 field, which are skipped.
      ...varint(6 << 3),
      ...varint(300),
      ...varint(7 << 3 | 1),
      ...List.filled(8, 0),
      ...varint(8 << 3 | 5),
      ...List.filled(4, 0),
    ]);

    expect(AndroidManifest(bytes).packageName, 'com.example.app');
  });

  test('skips a package attribute in a namespace', () {
    final bytes = manifest([
      ...stringField(3, 'manifest'),
      ...attribute('package', 'com.example.other', namespace: androidNamespace),
    ]);

    expect(
      () => AndroidManifest(bytes).packageName,
      throwsA(
        isA<ReleaseException>().having(
          (e) => e.message,
          'message',
          'The manifest has no package.',
        ),
      ),
    );
  });

  test('throws without a root element', () {
    expect(
      () => AndroidManifest(stringField(2, 'text')).packageName,
      throwsA(isA<ReleaseException>()),
    );
  });

  test('throws when the root element is not manifest', () {
    expect(
      () =>
          AndroidManifest(manifest(stringField(3, 'application'))).packageName,
      throwsA(isA<ReleaseException>()),
    );
  });

  test('throws for a cut off field', () {
    expect(
      () => AndroidManifest([...varint(1 << 3 | 2), 10, 1]).packageName,
      throwsA(isA<ReleaseException>()),
    );
  });

  test('throws for a cut off varint', () {
    expect(
      () => const AndroidManifest([0x80]).packageName,
      throwsA(isA<ReleaseException>()),
    );
  });

  test('throws for an unknown wire type', () {
    expect(
      () => AndroidManifest(varint(1 << 3 | 3)).packageName,
      throwsA(
        isA<ReleaseException>().having(
          (e) => e.message,
          'message',
          contains('wire type 3'),
        ),
      ),
    );
  });
}
