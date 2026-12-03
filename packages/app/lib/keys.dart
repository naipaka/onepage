import 'package:flutter/foundation.dart';

/// Short alias for [Keys], so call sites read as `K.homePage`.
typedef K = Keys;

/// Keys used for Patrol integration tests.
class Keys {
  /// Creates the key namespace; only static members are used.
  const new();

  /// Root of the home page.
  static const homePage = Key('homePage');

  /// The scrollable diary calendar on the home page.
  static const diaryCalendar = Key('diaryCalendar');

  /// Opens the calendar date picker.
  static const diaryDatePickerButton = Key('diaryDatePickerButton');

  /// Adds a photo to the focused diary.
  static const addPhotoButton = Key('addPhotoButton');

  /// Opens the notifications page from the drawer.
  static const notificationsMenuItem = Key('notificationsMenuItem');

  /// The photo of the diary for a calendar day.
  static Key diaryPhoto(DateTime date) =>
      ValueKey(('diaryPhoto', DateTime(date.year, date.month, date.day)));

  /// The diary text field for a calendar day.
  static Key diaryTextField(DateTime date) =>
      ValueKey(DateTime(date.year, date.month, date.day));
}
