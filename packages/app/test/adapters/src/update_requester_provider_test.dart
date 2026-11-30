import 'package:configurator/configurator.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:onepage/adapters/adapters.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:provider_utils/provider_utils.dart';
import 'package:update_requester/update_requester.dart';

/// An update request for [version] with the message `Update`.
class _FakeUpdateRequestState extends UpdateRequestState {
  new(this.version);

  final String version;

  @override
  UpdateRequest build() =>
      UpdateRequest.fromJson({'version': version, 'message': 'Update'});
}

void main() {
  group('updateRequestMessageProvider', () {
    String? updateRequestMessage({required String requestedVersion}) {
      final container = ProviderContainer(
        retry: noRetry,
        overrides: [
          updateRequesterProvider.overrideWithValue(
            UpdateRequester(
              configurator: _FakeConfigurator(),
              packageInfo: PackageInfo(
                appName: 'OnePage',
                packageName: 'onepage',
                version: '1.1.0',
                buildNumber: '1',
              ),
            ),
          ),
          updateRequestStateProvider.overrideWith(
            () => _FakeUpdateRequestState(requestedVersion),
          ),
        ],
      );
      addTearDown(container.dispose);
      return container.read(updateRequestMessageProvider);
    }

    test('gives the message when the app is older than the request', () {
      expect(updateRequestMessage(requestedVersion: '1.2.0'), 'Update');
    });

    test('gives nothing when the app is as new as the request', () {
      expect(updateRequestMessage(requestedVersion: '1.1.0'), isNull);
    });
  });
}

class _FakeConfigurator extends Fake implements Configurator;
