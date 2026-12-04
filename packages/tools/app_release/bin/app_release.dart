import 'package:app_release/app_release.dart';

Future<void> main(List<String> args) =>
    AppReleaseCommandRunner(ReleaseContext.system()).runOrExit(args);
