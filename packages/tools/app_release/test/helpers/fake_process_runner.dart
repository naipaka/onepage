import 'package:app_release/src/process_runner.dart';

/// A command that [FakeProcessRunner] ran.
typedef RunCommand = ({
  String executable,
  List<String> arguments,
  String? workingDirectory,
});

/// What [FakeProcessRunner] does for a command, which may create files and
/// returns its output.
typedef FakeCommandHandler = Object? Function(RunCommand command);

/// A [ProcessRunner] that records the commands and answers them with
/// [handler] instead of running them.
class FakeProcessRunner implements ProcessRunner {
  new(this.handler);

  final FakeCommandHandler handler;

  final commands = <RunCommand>[];

  Object? _run(
    String executable,
    List<String> arguments,
    String? workingDirectory,
  ) {
    final command = (
      executable: executable,
      arguments: arguments,
      workingDirectory: workingDirectory,
    );
    commands.add(command);
    return handler(command);
  }

  @override
  Future<void> stream(
    String executable,
    List<String> arguments, {
    String? workingDirectory,
  }) async {
    _run(executable, arguments, workingDirectory);
  }

  @override
  Future<String> capture(
    String executable,
    List<String> arguments, {
    String? workingDirectory,
  }) async => _run(executable, arguments, workingDirectory) as String? ?? '';

  @override
  Future<List<int>> captureBytes(
    String executable,
    List<String> arguments, {
    String? workingDirectory,
  }) async => _run(executable, arguments, workingDirectory) as List<int>? ?? [];
}
