import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'domain/date_key.dart';
import 'features/auth/auth_gate.dart';
import 'features/common/widgets/responsive_bounds.dart';
import 'state/providers.dart';
import 'theme/cycle_theme.dart';

class SiklusApp extends ConsumerStatefulWidget {
  const SiklusApp({super.key});

  @override
  ConsumerState<SiklusApp> createState() => _SiklusAppState();
}

class _SiklusAppState extends ConsumerState<SiklusApp>
    with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      final nowDate = dateOnly(DateTime.now());
      if (nowDate != ref.read(todayProvider)) {
        ref.invalidate(todayProvider);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final themeMode = ref.watch(themeModeProvider);
    return MaterialApp(
      title: 'Siklus',
      debugShowCheckedModeBanner: false,
      theme: CycleTheme.lightTheme,
      darkTheme: CycleTheme.darkTheme,
      themeMode: themeMode,
      builder: (context, child) => ResponsiveBounds(
        child: child ?? const SizedBox.shrink(),
      ),
      home: const AuthGate(),
    );
  }
}

typedef CycleApp = SiklusApp;
