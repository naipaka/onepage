/// Helpers for tests of code that schedules notifications through
/// `NotificationClient`.
library;

import 'package:flutter_local_notifications/flutter_local_notifications.dart';

/// The IDs of the scheduled notifications that have not been shown yet.
Future<List<int>> scheduledNotificationIds() async {
  final requests = await FlutterLocalNotificationsPlugin()
      .pendingNotificationRequests();
  return [for (final request in requests) request.id];
}

/// Cancels every scheduled notification.
Future<void> cancelScheduledNotifications() {
  return FlutterLocalNotificationsPlugin().cancelAll();
}
