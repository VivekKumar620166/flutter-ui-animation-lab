abstract class TelemetryLocalDataSource {
  double readInitialFactor();
  double nextFactor(double current);
}

class InMemoryTelemetryLocalDataSource implements TelemetryLocalDataSource {
  @override
  double readInitialFactor() => 0.42;

  @override
  double nextFactor(double current) =>
      current >= 0.92 ? 0.25 : (current + 0.25).clamp(0.0, 1.0);
}
