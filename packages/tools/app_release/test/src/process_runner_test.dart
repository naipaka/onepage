import 'dart:io';

import 'package:app_release/src/process_runner.dart';
import 'package:app_release/src/release_exception.dart';
import 'package:test/test.dart';

void main() {
  const runner = ProcessRunner();

  test('streams a command that succeeds', () async {
    await expectLater(
      runner.stream('true', [], workingDirectory: Directory.systemTemp.path),
      completes,
    );
  });

  test('throws when a streamed command fails', () async {
    await expectLater(
      runner.stream('false', []),
      throwsA(
        isA<ReleaseException>().having(
          (e) => e.toString(),
          'message',
          '`false ` exited with 1.',
        ),
      ),
    );
  });

  test('captures the output as text', () async {
    expect(await runner.capture('printf', ['日本語']), '日本語');
  });

  test('captures the output as bytes', () async {
    expect(await runner.captureBytes('printf', [r'\001\002']), [1, 2]);
  });

  test('throws with the error output when a captured command fails', () async {
    await expectLater(
      runner.capture('sh', ['-c', 'echo broken >&2; exit 3']),
      throwsA(
        isA<ReleaseException>().having(
          (e) => e.message,
          'message',
          allOf(contains('exited with 3'), contains('broken')),
        ),
      ),
    );
  });
}
