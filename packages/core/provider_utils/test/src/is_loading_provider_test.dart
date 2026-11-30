import 'package:flutter_test/flutter_test.dart';
import 'package:provider_utils/src/is_loading_provider.dart';

import '../util/provider_container.dart';

void main() {
  group('IsLoading', () {
    test('Initial state of isLoadingProvider should be false', () {
      final container = createContainer();
      expect(container.read(isLoadingProvider), false);
    });

    group('hide', () {
      test('Calling hide should set the state to false', () {
        final container = createContainer();
        container.read(isLoadingProvider.notifier).show();
        container.read(isLoadingProvider.notifier).hide();
        expect(container.read(isLoadingProvider), false);
      });

      test('Calling hide multiple times should keep the state false', () {
        final container = createContainer();
        container.read(isLoadingProvider.notifier).hide();
        container.read(isLoadingProvider.notifier).hide();

        expect(container.read(isLoadingProvider), false);
      });
    });

    group('show', () {
      test('Calling show should set the state to true', () {
        final container = createContainer();
        container.read(isLoadingProvider.notifier).show();
        expect(container.read(isLoadingProvider), true);
      });

      test('Calling show multiple times should keep the state true', () {
        final container = createContainer();
        container.read(isLoadingProvider.notifier).show();
        container.read(isLoadingProvider.notifier).show();
        expect(container.read(isLoadingProvider), true);
      });
    });
  });
}
