import 'package:app_checker/app_checker.dart';
import 'package:in_app_reviewer/in_app_reviewer.dart';
import 'package:mocktail/mocktail.dart';
import 'package:notification_client/notification_client.dart';
import 'package:prefs_client/prefs_client.dart';
import 'package:store_review/store_review.dart';
import 'package:tracker/tracker.dart';

class MockAppChecker extends Mock implements AppChecker;

class MockInAppReviewer extends Mock implements InAppReviewer;

class MockNotificationClient extends Mock implements NotificationClient;

class MockPrefsClient extends Mock implements PrefsClient;

class MockStoreReview extends Mock implements StoreReview;

class MockTracker extends Mock implements Tracker;
