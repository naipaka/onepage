import 'package:mocktail/mocktail.dart';
import 'package:prefs_client/prefs_client.dart';
import 'package:store_review/store_review.dart';

class MockPrefsClient extends Mock implements PrefsClient;

class MockStoreReview extends Mock implements StoreReview;
