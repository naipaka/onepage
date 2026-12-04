import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:notification_client/testing.dart';

import 'utils/mock_local_notifications.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  final calls = <String>[];

  setUpAll(AndroidFlutterLocalNotificationsPlugin.registerWith);

  setUp(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, (methodCall) async {
          calls.add(methodCall.method);
          return switch (methodCall.method) {
            'pendingNotificationRequests' => [
              {'id': 1, 'title': 'Title', 'body': 'Body', 'payload': null},
              {'id': 3, 'title': 'Title', 'body': 'Body', 'payload': null},
            ],
            _ => null,
          };
        });
  });

  tearDown(() {
    calls.clear();
    tearDownMockLocalNotification();
  });

  test(
    'scheduledNotificationIds returns the IDs of pending requests',
    () async {
      expect(await scheduledNotificationIds(), [1, 3]);
    },
  );

  test('cancelScheduledNotifications cancels every notification', () async {
    await cancelScheduledNotifications();

    expect(calls, ['cancelAll']);
  });
}
