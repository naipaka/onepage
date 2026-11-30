import 'package:onepage/adapters/adapters.dart';

/// An initialization that runs [initialize] in place of the startup work.
class FakeInitialization extends Initialization {
  new(this.initialize);

  /// The work that the initialization runs.
  final Future<void> Function() initialize;

  @override
  Future<void> build() => initialize();
}
