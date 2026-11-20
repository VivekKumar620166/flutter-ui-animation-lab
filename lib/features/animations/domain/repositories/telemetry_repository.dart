import '../entities/telemetry_load_entity.dart';

abstract class TelemetryRepository {
  TelemetryLoadEntity loadInitial();
  TelemetryLoadEntity stepLoad(double current);
}
