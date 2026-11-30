import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'core/theme.dart';
import 'features/common/first_use_notice.dart';
import 'features/shell/app_shell.dart';

void main() {
  runApp(const ProviderScope(child: SunoDobaraApp()));
}

class SunoDobaraApp extends StatelessWidget {
  const SunoDobaraApp({super.key, this.home});

  /// Overridable for tests.
  final Widget? home;

  @override
  Widget build(BuildContext context) => MaterialApp(
        title: 'SunoDobara',
        debugShowCheckedModeBanner: false,
        theme: buildTheme(),
        home: home ?? const FirstUseNotice(child: AppShell()),
      );
}
