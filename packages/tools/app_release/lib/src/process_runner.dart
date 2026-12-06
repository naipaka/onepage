import 'dart:convert';
import 'dart:io';

import 'release_exception.dart';

/// {@template app_release.ProcessRunner}
/// Runs the external commands of a release, such as `flutter`, `xcodebuild`,
/// and `codesign`, and fails with a [ReleaseException] when one fails.
/// {@endtemplate}
class ProcessRunner {
  /// {@macro app_release.ProcessRunner}
  const new();

  /// Runs a command that prints its progress, such as a build, with its
  /// output shown as it runs.
  Future<void> stream(
    String executable,
    List<String> arguments, {
    String? workingDirectory,
  }) async {
    final process = await Process.start(
      executable,
      arguments,
      workingDirectory: workingDirectory,
      mode: ProcessStartMode.inheritStdio,
    );
    final exitCode = await process.exitCode;
    if (exitCode != 0) {
      throw ReleaseException(
        '`$executable ${arguments.join(' ')}` exited with $exitCode.',
      );
    }
  }

  /// Runs a command and returns its standard output as text.
  Future<String> capture(
    String executable,
    List<String> arguments, {
    String? workingDirectory,
  }) async {
    final result = await Process.run(
      executable,
      arguments,
      workingDirectory: workingDirectory,
      stdoutEncoding: utf8,
      stderrEncoding: utf8,
    );
    _check(executable, arguments, result);
    return result.stdout as String;
  }

  /// Runs a command and returns its standard output as bytes.
  Future<List<int>> captureBytes(
    String executable,
    List<String> arguments, {
    String? workingDirectory,
  }) async {
    final result = await Process.run(
      executable,
      arguments,
      workingDirectory: workingDirectory,
      stdoutEncoding: null,
      stderrEncoding: utf8,
    );
    _check(executable, arguments, result);
    return result.stdout as List<int>;
  }

  void _check(String executable, List<String> arguments, ProcessResult result) {
    if (result.exitCode != 0) {
      throw ReleaseException(
        '`$executable ${arguments.join(' ')}` exited with '
        '${result.exitCode}:\n${result.stderr}',
      );
    }
  }
}
