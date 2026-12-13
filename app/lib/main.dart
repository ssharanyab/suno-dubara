import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'core/providers.dart';
import 'core/theme.dart';
import 'features/common/first_use_notice.dart';
import 'features/shell/app_shell.dart';

void main() {
  runApp(const ProviderScope(child: SunoDobaraApp()));
}

class SunoDobaraApp extends ConsumerWidget {
  const SunoDobaraApp({super.key, this.home});

  /// Overridable for tests.
  final Widget? home;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final large = ref.watch(prefsProvider).valueOrNull?.largeText ?? false;
    return MaterialApp(
      title: 'SunoDobara',
      debugShowCheckedModeBanner: false,
      theme: buildTheme(),
      // "Larger text" in Settings scales every screen, on top of the phone's own setting.
      builder: (context, child) {
        final media = MediaQuery.of(context);
        final base = media.textScaler.scale(1);
        return MediaQuery(
          data: media.copyWith(textScaler: TextScaler.linear(large ? base * 1.2 : base)),
          child: MeshBackground(child: child!),
        );
      },
      home: home ?? const FirstUseNotice(child: AppShell()),
    );
  }
}
