import 'dart:ui';

import 'package:material_ui/material_ui.dart';
import 'package:onepage/app.dart';
import 'package:onepage/pages/pages.dart';
import 'package:onepage/widgets/widgets.dart';
import 'package:widgets/widgets.dart';

import 'common.dart';

void main() {
  patrol('splits a half-open screen at the fold', ($) async {
    await createApp($);

    bool isVerticalHalfOpenedFold(DisplayFeature feature) {
      final isHalfOpened =
          feature.state == DisplayFeatureState.postureHalfOpened;
      final isVertical = feature.bounds.height > feature.bounds.width;
      return isHalfOpened && isVertical;
    }

    final fold = MediaQuery.displayFeaturesOf(
      $.tester.element($(App)),
    ).where(isVerticalHalfOpenedFold).firstOrNull;
    if (fold == null) {
      markTestSkipped('The device is not half open along a vertical fold.');
      return;
    }

    expect($.tester.getRect($(K.homePage)).left, fold.bounds.right);
    expect($(MonthCalendar), findsOneWidget);

    await $(NavigationPaneRail).$(Icons.notifications_outlined).tap();

    final page = $.tester.getRect($(NotificationsPage));
    expect(page.left, $.tester.getRect($(NavigationPaneRail)).right);
    expect(page.right, fold.bounds.left);
    expect($(K.diaryCalendar).hitTestable(), findsOneWidget);
  });
}
