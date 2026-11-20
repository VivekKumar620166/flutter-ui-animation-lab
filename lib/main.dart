import 'package:flutter/material.dart';
import 'core/constants/lab_constants.dart';
import 'core/theme/app_theme.dart';
import 'features/animations/data/datasources/telemetry_local_ds.dart';
import 'features/animations/data/repositories/telemetry_repository_impl.dart';
import 'features/animations/domain/usecases/step_telemetry_load_usecase.dart';
import 'features/animations/presentation/pages/animation_lab_page.dart';

void main() {
  runApp(const AnimationLabApp());
}

class AnimationLabApp extends StatelessWidget {
  const AnimationLabApp({super.key});

  @override
  Widget build(BuildContext context) {
    final repo = TelemetryRepositoryImpl(InMemoryTelemetryLocalDataSource());
    return MaterialApp(
      title: LabStrings.appTitle,
      debugShowCheckedModeBanner: false,
      theme: LabTheme.dark(),
      home: AnimationLabPage(
        repository: repo,
        stepLoad: StepTelemetryLoadUseCase(repo),
      ),
    );
  }
}
