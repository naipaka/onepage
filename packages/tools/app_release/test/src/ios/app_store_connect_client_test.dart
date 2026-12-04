import 'dart:convert';
import 'dart:io';

import 'package:app_release/src/ios/app_store_connect_client.dart';
import 'package:app_release/src/release_exception.dart';
import 'package:http/http.dart' as http;
import 'package:test/test.dart';

import '../../helpers/fake_app_store_connect.dart';

void main() {
  late Directory directory;
  late AppStoreConnectCredentials credentials;

  setUp(() async {
    directory = Directory.systemTemp.createTempSync('client_test');
    credentials = await createCredentials(directory);
  });

  tearDown(() => directory.deleteSync(recursive: true));

  group('AppStoreConnectCredentials.fromEnvironment', () {
    test('reads the key from the environment', () {
      final read = AppStoreConnectCredentials.fromEnvironment({
        'APP_STORE_CONNECT_API_KEY_ID': 'id',
        'APP_STORE_CONNECT_API_ISSUER_ID': 'issuer',
        'APP_STORE_CONNECT_API_KEY_PATH': 'key.p8',
      });

      expect(read.keyId, 'id');
      expect(read.issuerId, 'issuer');
      expect(read.privateKeyPath, 'key.p8');
    });

    test('throws for a missing or empty variable', () {
      expect(
        () => AppStoreConnectCredentials.fromEnvironment({
          'APP_STORE_CONNECT_API_KEY_ID': 'id',
          'APP_STORE_CONNECT_API_ISSUER_ID': '',
        }),
        throwsA(
          isA<ReleaseException>().having(
            (e) => e.message,
            'message',
            contains('APP_STORE_CONNECT_API_ISSUER_ID'),
          ),
        ),
      );
    });
  });

  test(
    'signs each request with an ES256 token for App Store Connect',
    () async {
      final server = FakeAppStoreConnect({
        'GET /v1/apps': (_) => {'data': <Object>[]},
      });
      final client = AppStoreConnectClient(
        credentials: credentials,
        httpClient: server.httpClient,
      );

      final response = await client.get('/v1/apps', {'filter[bundleId]': 'a'});

      expect(response, {'data': <Object>[]});
      expect(server.requests.single.query, {'filter[bundleId]': 'a'});
      final token = server.authorizations.single.replaceFirst('Bearer ', '');
      final [header, payload, signature] = token.split('.');
      Map<String, Object?> decode(String part) =>
          jsonDecode(utf8.decode(base64Url.decode(base64Url.normalize(part))))
              as Map<String, Object?>;
      expect(decode(header), containsPair('alg', 'ES256'));
      expect(decode(header), containsPair('kid', 'TESTKEY'));
      expect(decode(payload), containsPair('iss', 'issuer'));
      expect(decode(payload), containsPair('aud', 'appstoreconnect-v1'));
      final claims = decode(payload);
      expect(
        (claims['exp']! as int) - (claims['iat']! as int),
        lessThanOrEqualTo(20 * 60),
      );
      // ES256 signs with the 64 bytes of R and S, not with DER.
      expect(base64Url.decode(base64Url.normalize(signature)), hasLength(64));
    },
  );

  test('sends the body of POST and PATCH as JSON', () async {
    final server = FakeAppStoreConnect({
      'POST /v1/things': (request) => {'data': request.body},
      'PATCH /v1/things/1': (_) => null,
    });
    final client = AppStoreConnectClient(
      credentials: credentials,
      httpClient: server.httpClient,
    );

    expect(
      await client.post('/v1/things', {'a': 1}),
      {
        'data': {'a': 1},
      },
    );
    expect(await client.patch('/v1/things/1', {'b': 2}), isEmpty);
    expect(server.bodyOf('PATCH /v1/things/1'), {'b': 2});
  });

  test('throws with the response for an error status', () async {
    final server = FakeAppStoreConnect({
      'GET /v1/apps': (_) => http.Response('{"errors":[]}', 409),
    });
    final client = AppStoreConnectClient(
      credentials: credentials,
      httpClient: server.httpClient,
    );

    await expectLater(
      client.get('/v1/apps'),
      throwsA(
        isA<ReleaseException>().having(
          (e) => e.message,
          'message',
          allOf(contains('409'), contains('GET /v1/apps'), contains('errors')),
        ),
      ),
    );
  });
}
