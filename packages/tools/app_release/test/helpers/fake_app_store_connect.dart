import 'dart:convert';
import 'dart:io';

import 'package:app_release/src/ios/app_store_connect_client.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:path/path.dart' as p;

/// A request that [FakeAppStoreConnect] received.
typedef ReceivedRequest = ({
  String method,
  String path,
  Map<String, String> query,
  Json? body,
});

/// Answers a request with a JSON body, or with a [http.Response] for a
/// status other than 200.
typedef FakeRoute = Object? Function(ReceivedRequest request);

/// Writes an EC P-256 key in the `.p8` form of App Store Connect to
/// [directory], and returns credentials that use it.
Future<AppStoreConnectCredentials> createCredentials(
  Directory directory,
) async {
  final key = File(p.join(directory.path, 'AuthKey_TESTKEY.p8'));
  final script =
      'openssl ecparam -name prime256v1 -genkey -noout | '
      'openssl pkcs8 -topk8 -nocrypt -out "${key.path}"';
  final result = await Process.run('sh', ['-c', script]);
  if (result.exitCode != 0) {
    throw StateError('openssl failed: ${result.stderr}');
  }
  return AppStoreConnectCredentials(
    keyId: 'TESTKEY',
    issuerId: 'issuer',
    privateKeyPath: key.path,
  );
}

/// An App Store Connect API that answers from [routes], keyed by the method
/// and the path, such as `GET /v1/apps`.
class FakeAppStoreConnect {
  new(this.routes);

  final Map<String, FakeRoute> routes;

  final requests = <ReceivedRequest>[];

  /// The authorization headers of the requests.
  final authorizations = <String>[];

  /// The requests other than GET, as `METHOD path`.
  List<String> get changes => [
    for (final request in requests)
      if (request.method != 'GET') '${request.method} ${request.path}',
  ];

  /// The body of the last request to `METHOD path`.
  Json? bodyOf(String route) => requests
      .lastWhere((request) => '${request.method} ${request.path}' == route)
      .body;

  late final http.Client httpClient = MockClient((request) async {
    final body = request.body.isEmpty ? null : jsonDecode(request.body) as Json;
    final received = (
      method: request.method,
      path: request.url.path,
      query: request.url.queryParameters,
      body: body,
    );
    requests.add(received);
    authorizations.add(request.headers[HttpHeaders.authorizationHeader]!);
    final route = routes['${request.method} ${request.url.path}'];
    if (route == null) {
      return http.Response('Not found', 404);
    }
    final response = route(received);
    if (response is http.Response) {
      return response;
    }
    return http.Response(
      response == null ? '' : jsonEncode(response),
      200,
      headers: {'content-type': 'application/json; charset=utf-8'},
    );
  });
}
