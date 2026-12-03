import 'dart:io';

import 'package:device_photos/device_photos.dart';
import 'package:device_photos/src/messages.g.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:photo_manager/photo_manager.dart';
import 'package:plugin_platform_interface/plugin_platform_interface.dart';

class _FakeNativeInteropApi implements DevicePhotosHostApiForNativeInterop {
  final calls = <String>[];
  int sdk = 34;
  List<bool> rationales = [];
  List<String> available = [];
  Map<String, String>? allowed;
  String copy = '';
  List<String>? ids;
  String? document;

  @override
  int sdkInt() {
    calls.add('sdkInt');
    return sdk;
  }

  @override
  bool shouldShowRationale() {
    calls.add('shouldShowRationale');
    return rationales.removeAt(0);
  }

  @override
  Future<List<String>> availablePhotos(List<String> ids) async {
    calls.add('availablePhotos');
    this.ids = ids;
    return available;
  }

  @override
  Future<Map<String, String>?> requestPhotos(List<String> ids) async {
    calls.add('requestPhotos');
    this.ids = ids;
    return allowed;
  }

  @override
  Future<String> copyDocument(String document) async {
    calls.add('copyDocument');
    this.document = document;
    return copy;
  }
}

class _FakePlugin extends Fake
    with MockPlatformInterfaceMixin
    implements PhotoManagerPlugin {
  PermissionState permission = PermissionState.authorized;
  PermissionState? answer;
  int permissionRequests = 0;
  int settingsOpened = 0;
  File? file;
  Exception? error;

  @override
  Future<PermissionState> requestPermissionExtend(
    PermissionRequestOption requestOption,
  ) async {
    permissionRequests++;
    return answer ?? permission;
  }

  @override
  Future<PermissionState> getPermissionState(
    PermissionRequestOption requestOption,
  ) async => permission;

  @override
  Future<void> openSetting() async => settingsOpened++;

  @override
  Future<Map<dynamic, dynamic>?> fetchEntityProperties(String id) async {
    return id == 'found'
        ? {
            'id': id,
            'type': 1,
            'width': 1,
            'height': 1,
            'duration': 0,
            'orientation': 0,
            'favorite': false,
            'title': 'photo.jpg',
            'modifiedDt': 0,
            'createDt': 0,
          }
        : null;
  }

  @override
  Future<String?> getFullFile(
    String id, {
    required bool isOrigin,
    PMProgressHandler? progressHandler,
    int subtype = 0,
    PMDarwinAVFileType? darwinFileType,
    PMCancelToken? cancelToken,
  }) async {
    if (error case final error?) {
      throw error;
    }
    return file?.path;
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('DevicePhotos', () {
    late _FakeNativeInteropApi api;
    late DevicePhotos devicePhotos;
    late _FakePlugin plugin;

    setUp(() {
      api = _FakeNativeInteropApi();
      devicePhotos = DevicePhotos.forTesting(
        DevicePhotosHostApi(nativeInteropApi: api),
      );
      plugin = _FakePlugin();
      PhotoManager.withPlugin(plugin);
      debugDefaultTargetPlatformOverride = TargetPlatform.android;
    });

    tearDown(() {
      debugDefaultTargetPlatformOverride = null;
    });

    test('does not look up the platform API when it is created', () {
      expect(DevicePhotos.new, returnsNormally);
    });

    group('accessOption', () {
      test(
        'is a request on Android 13 and later with photos on the device',
        () async {
          api.available = ['a'];

          expect(
            await devicePhotos.accessOption(['a', 'b']),
            DevicePhotoAccessOption.requestPhotos,
          );
          expect(api.ids, ['a', 'b']);
        },
      );

      test(
        'is nothing on Android 13 and later without photos on the device',
        () async {
          expect(
            await devicePhotos.accessOption(['a']),
            DevicePhotoAccessOption.none,
          );
        },
      );

      test('is nothing with full access on Android 12 and earlier', () async {
        api.sdk = 32;

        expect(
          await devicePhotos.accessOption(['a']),
          DevicePhotoAccessOption.none,
        );
      });

      test('is Settings without full access', () async {
        api.sdk = 32;
        for (final state in [PermissionState.limited, PermissionState.denied]) {
          plugin.permission = state;

          expect(
            await devicePhotos.accessOption(['a']),
            DevicePhotoAccessOption.openSettings,
          );
        }
      });

      test('does not ask the user', () async {
        api.sdk = 32;

        await devicePhotos.accessOption(['a']);

        expect(plugin.permissionRequests, 0);
      });

      test('reads the permission on iOS', () async {
        debugDefaultTargetPlatformOverride = TargetPlatform.iOS;

        expect(
          await devicePhotos.accessOption(['a']),
          DevicePhotoAccessOption.none,
        );
        expect(api.calls, isEmpty);
      });
    });

    group('access', () {
      test('is denied on Android 13 and later', () async {
        api.sdk = 33;

        expect(await devicePhotos.access, DevicePhotoAccess.denied);
      });

      test('maps the permission state without asking', () async {
        api.sdk = 32;
        final expected = {
          PermissionState.authorized: DevicePhotoAccess.full,
          PermissionState.limited: DevicePhotoAccess.limited,
          PermissionState.denied: DevicePhotoAccess.denied,
          PermissionState.restricted: DevicePhotoAccess.denied,
        };

        for (final MapEntry(:key, :value) in expected.entries) {
          plugin.permission = key;

          expect(await devicePhotos.access, value);
        }
        expect(plugin.permissionRequests, 0);
      });
    });

    group('requestAccess', () {
      test('is unavailable on Android 13 and later', () async {
        api.sdk = 33;

        expect(
          await devicePhotos.requestAccess(),
          DevicePhotoAccessRequest.unavailable,
        );
        expect(plugin.permissionRequests, 0);
      });

      test('does not ask with full access', () async {
        api.sdk = 32;

        expect(
          await devicePhotos.requestAccess(),
          DevicePhotoAccessRequest.allowed,
        );
        expect(plugin.permissionRequests, 0);
      });

      group('on iOS', () {
        setUp(() {
          debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
        });

        test('asks when it has not asked yet', () async {
          plugin
            ..permission = PermissionState.notDetermined
            ..answer = PermissionState.limited;

          expect(
            await devicePhotos.requestAccess(),
            DevicePhotoAccessRequest.allowed,
          );
          expect(plugin.permissionRequests, 1);
        });

        test('reports a declined request', () async {
          plugin
            ..permission = PermissionState.notDetermined
            ..answer = PermissionState.denied;

          expect(
            await devicePhotos.requestAccess(),
            DevicePhotoAccessRequest.declined,
          );
        });

        test('is unavailable after the user answered', () async {
          for (final state in [
            PermissionState.denied,
            PermissionState.limited,
          ]) {
            plugin.permission = state;

            expect(
              await devicePhotos.requestAccess(),
              DevicePhotoAccessRequest.unavailable,
            );
          }
          expect(plugin.permissionRequests, 0);
        });
      });

      group('on Android 12 and earlier', () {
        setUp(() {
          api.sdk = 32;
          plugin.permission = PermissionState.denied;
        });

        test('reports an allowed request', () async {
          api.rationales = [false];
          plugin.answer = PermissionState.authorized;

          expect(
            await devicePhotos.requestAccess(),
            DevicePhotoAccessRequest.allowed,
          );
        });

        test('reports a declined request', () async {
          for (final shown in [
            [false, true],
            [true, false],
          ]) {
            api.rationales = shown;

            expect(
              await devicePhotos.requestAccess(),
              DevicePhotoAccessRequest.declined,
            );
          }
        });

        test('is unavailable when no dialog appears', () async {
          api.rationales = [false, false];

          expect(
            await devicePhotos.requestAccess(),
            DevicePhotoAccessRequest.unavailable,
          );
        });
      });
    });

    group('read', () {
      test('returns the original file', () async {
        plugin.file = File('original.jpg');

        expect((await devicePhotos.read('found'))?.path, 'original.jpg');
      });

      test('returns null when the photo is missing', () async {
        expect(await devicePhotos.read('missing'), isNull);
      });

      test('returns null when the photo cannot be read', () async {
        plugin.error = PlatformException(code: 'denied');

        expect(await devicePhotos.read('found'), isNull);
      });
    });

    test('openSettings opens the app settings', () async {
      await devicePhotos.openSettings();

      expect(plugin.settingsOpened, 1);
    });

    group('requestPhotos', () {
      test('returns the allowed photos', () async {
        api.allowed = {'a': 'content://media/1'};

        expect(await devicePhotos.requestPhotos(['a']), {
          'a': 'content://media/1',
        });
        expect(api.ids, ['a']);
      });

      test('returns null when the user declines', () async {
        expect(await devicePhotos.requestPhotos(['a']), isNull);
      });
    });

    test('copyDocument returns the copy', () async {
      api.copy = '/tmp/copy';

      final file = await devicePhotos.copyDocument('content://document');

      expect(file.path, '/tmp/copy');
      expect(api.document, 'content://document');
    });
  });
}
