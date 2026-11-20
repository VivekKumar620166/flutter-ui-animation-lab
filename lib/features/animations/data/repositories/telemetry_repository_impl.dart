import '../../domain/entities/telemetry_load_entity.dart';
import '../../domain/repositories/telemetry_repository.dart';
import '../datasources/telemetry_local_ds.dart';

class TelemetryRepositoryImpl implements TelemetryRepository {
  const TelemetryRepositoryImpl(this._local);

  final TelemetryLocalDataSource _local;

  @override
  TelemetryLoadEntity loadInitial() =>
      TelemetryLoadEntity(loadFactor: _local.readInitialFactor());

  @override
  TelemetryLoadEntity stepLoad(double current) =>
      TelemetryLoadEntity(loadFactor: _local.nextFactor(current));
}
