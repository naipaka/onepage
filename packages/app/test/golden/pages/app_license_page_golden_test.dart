@Tags(['golden'])
library;

import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:onepage/pages/pages.dart';

import '../golden_test_helpers.dart';

void main() {
  group('AppLicensePage Golden Tests', () {
    setUp(() {
      LicenseRegistry.reset();
      LicenseRegistry.addLicense(
        () => Stream.fromIterable(const [
          LicenseEntryWithLineBreaks(['onepage'], 'Copyright One Page.'),
          LicenseEntryWithLineBreaks(
            ['flutter', 'engine'],
            '    THE LICENSE\n\n'
            'Redistribution and use in source and binary forms are '
            'permitted provided that the following conditions are met:\n\n'
            '  * Redistributions of source code must retain the above '
            'copyright notice.',
          ),
          LicenseEntryWithLineBreaks(['flutter'], 'Another license.'),
        ]),
      );
    });

    tearDown(LicenseRegistry.reset);

    for (final variant in GoldenVariant.values) {
      testWidgets('renders the packages with ${variant.suffix}', (
        tester,
      ) async {
        await GoldenTestHelpers.expectGoldenMatches(
          tester,
          const AppLicensePage(),
          'app_license_page',
          variant: variant,
        );
      });

      testWidgets('renders the licenses of a package with ${variant.suffix}', (
        tester,
      ) async {
        await GoldenTestHelpers.expectGoldenMatches(
          tester,
          const PackageLicensePage(packageName: 'flutter'),
          'package_license_page',
          variant: variant,
        );
      });
    }
  });
}
