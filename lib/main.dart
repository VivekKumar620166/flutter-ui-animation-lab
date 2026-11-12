import 'package:flutter/material.dart';
import 'core/constants/lab_constants.dart';
import 'core/theme/app_theme.dart';
import 'features/animations/presentation/pages/animation_lab_page.dart';

void main() {
  runApp(const AnimationLabApp());
}

class AnimationLabApp extends StatelessWidget {
  const AnimationLabApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: LabStrings.appTitle,
      debugShowCheckedModeBanner: false,
      theme: LabTheme.dark(),
      home: const AnimationLabPage(),
    );
  }
}
