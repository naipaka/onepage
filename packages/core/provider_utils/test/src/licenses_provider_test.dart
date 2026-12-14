import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider_utils/provider_utils.dart';

import '../util/provider_container.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('Licenses', () {
    test('puts the package of the first entry first, and sorts the others '
        'regardless of case', () {
      final licenses = Licenses.fromEntries(const [
        LicenseEntryWithLineBreaks(['the_app'], 'app license'),
        LicenseEntryWithLineBreaks(['zeta', 'Beta'], 'shared license'),
        LicenseEntryWithLineBreaks(['alpha'], 'alpha license'),
      ]);

      expect(licenses.packages, ['the_app', 'alpha', 'Beta', 'zeta']);
    });

    test('collects the licenses of each package', () {
      const shared = LicenseEntryWithLineBreaks(['a', 'b'], 'shared');
      const onlyA = LicenseEntryWithLineBreaks(['a'], 'only a');
      final licenses = Licenses.fromEntries(const [shared, onlyA]);

      expect(licenses.entriesOf('a'), [shared, onlyA]);
      expect(licenses.entriesOf('b'), [shared]);
    });

    test('has no licenses for a package the app is not built with', () {
      final licenses = Licenses.fromEntries(const []);

      expect(licenses.packages, isEmpty);
      expect(licenses.entriesOf('unknown'), isEmpty);
    });
  });

  group('licensesProvider and licenseParagraphsProvider', () {
    setUp(() {
      LicenseRegistry.reset();
      LicenseRegistry.addLicense(
        () => Stream.fromIterable(const [
          LicenseEntryWithLineBreaks(['the_app'], 'first\n\nsecond'),
          LicenseEntryWithLineBreaks(['the_app'], 'another'),
        ]),
      );
    });

    tearDown(LicenseRegistry.reset);

    test('reads the licenses from the registry', () async {
      final container = createContainer();

      final licenses = await container.read(licensesProvider.future);

      expect(licenses.packages, ['the_app']);
      expect(licenses.entriesOf('the_app'), hasLength(2));
    });

    test('splits each license of a package into paragraphs', () async {
      final container = createContainer();

      final paragraphs = await container.read(
        licenseParagraphsProvider('the_app').future,
      );

      expect(
        [
          for (final license in paragraphs)
            [for (final paragraph in license) paragraph.text],
        ],
        [
          ['first', 'second'],
          ['another'],
        ],
      );
    });
  });
}
