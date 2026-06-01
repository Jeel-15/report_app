import 'package:flutter/material.dart';
import 'core/constants/app_theme.dart';
import 'core/router/app_router.dart';

class StitchReportGenApp extends StatelessWidget {
  const StitchReportGenApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp.router(
      title: 'Stitch ReportGen',
      theme: AppTheme.light,
      routerConfig: appRouter,
      debugShowCheckedModeBanner: false,
    );
  }
}
