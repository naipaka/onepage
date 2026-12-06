import 'dart:convert';
import 'dart:io';

import 'package:dart_jsonwebtoken/dart_jsonwebtoken.dart';
import 'package:http/http.dart' as http;

import '../release_exception.dart';

/// A JSON object of the App Store Connect API.
typedef Json = Map<String, Object?>;

/// {@template app_release.AppStoreConnectCredentials}
/// An API key of App Store Connect.
///
/// Cloud signing during the export needs a key with the Admin role.
/// {@endtemplate}
final class AppStoreConnectCredentials {
  /// {@macro app_release.AppStoreConnectCredentials}
  const new({
    required this.keyId,
    required this.issuerId,
    required this.privateKeyPath,
  });

  /// {@macro app_release.AppStoreConnectCredentials}
  ///
  /// Reads the key from `APP_STORE_CONNECT_API_KEY_PATH` (the `.p8` file),
  /// `APP_STORE_CONNECT_API_KEY_ID`, and `APP_STORE_CONNECT_API_ISSUER_ID`.
  factory fromEnvironment(
    Map<String, String> environment,
  ) {
    String read(String name) {
      final value = environment[name];
      if (value == null || value.isEmpty) {
        throw ReleaseException('Set the environment variable $name.');
      }
      return value;
    }

    return AppStoreConnectCredentials(
      keyId: read('APP_STORE_CONNECT_API_KEY_ID'),
      issuerId: read('APP_STORE_CONNECT_API_ISSUER_ID'),
      privateKeyPath: read('APP_STORE_CONNECT_API_KEY_PATH'),
    );
  }

  /// The ID of the key.
  final String keyId;

  /// The ID of the team's issuer of the key.
  final String issuerId;

  /// The path of the `.p8` file of the key.
  final String privateKeyPath;
}

/// {@template app_release.AppStoreConnectClient}
/// Sends requests to the App Store Connect API.
/// {@endtemplate}
final class AppStoreConnectClient {
  /// {@macro app_release.AppStoreConnectClient}
  new({
    required this.credentials,
    required this._httpClient,
  });

  /// The key that signs the requests.
  final AppStoreConnectCredentials credentials;

  final http.Client _httpClient;

  /// Sends a GET request to [path] and returns the response body.
  Future<Json> get(String path, [Map<String, String>? query]) =>
      _send('GET', path, query: query);

  /// Sends a POST request to [path] with [body] and returns the response
  /// body.
  Future<Json> post(String path, Json body) => _send('POST', path, body: body);

  /// Sends a PATCH request to [path] with [body] and returns the response
  /// body.
  Future<Json> patch(String path, Json body) =>
      _send('PATCH', path, body: body);

  Future<Json> _send(
    String method,
    String path, {
    Map<String, String>? query,
    Json? body,
  }) async {
    final request =
        http.Request(
            method,
            Uri.https('api.appstoreconnect.apple.com', path, query),
          )
          ..headers[HttpHeaders.authorizationHeader] = 'Bearer ${_token()}'
          ..headers[HttpHeaders.contentTypeHeader] = 'application/json';
    if (body != null) {
      request.body = jsonEncode(body);
    }
    final response = await http.Response.fromStream(
      await _httpClient.send(request),
    );
    if (response.statusCode >= 300) {
      throw ReleaseException(
        'App Store Connect returned ${response.statusCode} for '
        '$method $path:\n${response.body}',
      );
    }
    if (response.body.isEmpty) {
      return {};
    }
    return jsonDecode(response.body) as Json;
  }

  /// A token for one request. App Store Connect accepts a token that expires
  /// within 20 minutes.
  String _token() {
    final jwt = JWT(
      {'aud': 'appstoreconnect-v1'},
      issuer: credentials.issuerId,
      header: {'kid': credentials.keyId},
    );
    return jwt.sign(
      ECPrivateKey(File(credentials.privateKeyPath).readAsStringSync()),
      algorithm: JWTAlgorithm.ES256,
      expiresIn: const Duration(minutes: 10),
    );
  }
}
