import 'dart:convert';

import 'package:googleapis/androidpublisher/v3.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

/// A Google Play Developer API for the app `com.example.app` with an edit
/// `e1`, whose production track has the version codes in [releasedCodes] and
/// which has the bundles in [uploadedCodes].
class FakeGooglePlay {
  new({
    this.releasedCodes = const [],
    this.uploadedCodes = const [],
  });

  final List<String> releasedCodes;

  final List<int> uploadedCodes;

  /// The requests, as `METHOD path`, without the common start of the path.
  final requests = <String>[];

  /// The bytes uploaded as the bundle.
  final uploaded = <int>[];

  /// The track that the edit updated.
  Map<String, Object?>? updatedTrack;

  static const _path = '/androidpublisher/v3/applications/com.example.app';

  late final api = AndroidPublisherApi(
    MockClient((request) async {
      final path = request.url.path
          .replaceFirst('/resumable/upload', '')
          .replaceFirst(_path, '');
      final route = '${request.method} $path';
      requests.add(route);
      http.Response json(Object body) => http.Response(
        jsonEncode(body),
        200,
        headers: {'content-type': 'application/json; charset=utf-8'},
      );
      switch (route) {
        case 'POST /edits':
          return json({'id': 'e1'});
        case 'GET /edits/e1/tracks/production':
          return json({
            'track': 'production',
            'releases': [
              {'versionCodes': releasedCodes, 'status': 'completed'},
            ],
          });
        case 'GET /edits/e1/bundles':
          return json({
            'bundles': [
              for (final code in uploadedCodes) {'versionCode': code},
            ],
          });
        case 'POST /edits/e1/bundles':
          return http.Response(
            '',
            200,
            headers: {'location': 'https://upload.example.com/session'},
          );
        case 'PUT /session':
          uploaded.addAll(request.bodyBytes);
          return json({'versionCode': 20});
        case 'PUT /edits/e1/tracks/production':
          updatedTrack = jsonDecode(request.body) as Map<String, Object?>;
          return json(updatedTrack!);
        case 'POST /edits/e1:commit':
          return json({'id': 'e1'});
        case 'DELETE /edits/e1':
          return http.Response('', 204);
      }
      return http.Response('Not found: $route', 404);
    }),
  );
}
