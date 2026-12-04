import 'dart:io';

import 'package:clock/clock.dart';
import 'package:i18n/i18n.dart';

import 'common.dart';

/// Needs at least one image in the gallery of the emulator. Skipped on iOS,
/// where picking from the photo picker times out in Patrol.
void main() {
  patrol('adds a photo from the gallery to the diary of a day', ($) async {
    await createApp($);

    // A day of the first screen that has no photo yet, so that the test can
    // run again on the same device.
    final today = clock.now();
    final date = [
      for (var days = 0; days < 4; days++) today.add(Duration(days: days)),
    ].firstWhere((date) => !$(K.diaryPhoto(date)).exists);

    await $(K.diaryCalendar).$(K.diaryTextField(date)).tap();
    await $(K.addPhotoButton).tap();
    final notice = $(t.home.photoSelector.notice.confirm);
    if (notice.exists) {
      await notice.tap();
    }
    await $.platform.mobile.pickImageFromGallery(index: 0);

    await $(K.diaryPhoto(date)).waitUntilExists(
      timeout: const Duration(seconds: 30),
    );
  }, skip: Platform.isIOS);
}
