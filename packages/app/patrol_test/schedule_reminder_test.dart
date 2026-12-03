import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:material_ui/material_ui.dart';

import 'common.dart';

void main() {
  patrol('schedules a reminder when one is turned on', ($) async {
    final notifications = FlutterLocalNotificationsPlugin();
    await createApp($);

    await $(DrawerButton).tap();
    await $(K.notificationsMenuItem).tap();
    // Android can ask twice in a row.
    while (await $.platform.mobile.isPermissionDialogVisible(
      timeout: const Duration(seconds: 5),
    )) {
      await $.platform.mobile.grantPermissionWhenInUse();
    }

    final reminderSwitch = $(Switch).first;
    await reminderSwitch.waitUntilVisible();
    if ($.tester.widget<Switch>(reminderSwitch).value) {
      await reminderSwitch.tap();
    }
    await notifications.cancelAll();

    await reminderSwitch.tap();
    await $.pumpAndSettle();

    expect($.tester.widget<Switch>(reminderSwitch).value, isTrue);
    expect(await notifications.pendingNotificationRequests(), isNotEmpty);
  });
}
