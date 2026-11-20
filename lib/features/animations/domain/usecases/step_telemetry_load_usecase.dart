import '../entities/telemetry_load_entity.dart';
import '../repositories/telemetry_repository.dart';

class StepTelemetryLoadUseCase {
  const StepTelemetryLoadUseCase(this._repository);

  final TelemetryRepository _repository;

  TelemetryLoadEntity call(double current) => _repository.stepLoad(current);
}
