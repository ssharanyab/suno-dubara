import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'features/home/home_page.dart';
import 'features/settings/settings_page.dart';
import 'features/voice/voice_page.dart';

void main() {
  runApp(const ProviderScope(child: SunoDobaraApp()));
}

class SunoDobaraApp extends StatelessWidget {
  const SunoDobaraApp({super.key});

  @override
  Widget build(BuildContext context) {
    const ink = Color(0xFF142C36);
    const teal = Color(0xFF006D68);
    return MaterialApp(
      title: 'SunoDobara',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        scaffoldBackgroundColor: const Color(0xFFF7F7F1),
        colorScheme: ColorScheme.fromSeed(
          seedColor: teal,
          primary: teal,
          onPrimary: Colors.white,
          surface: const Color(0xFFF7F7F1),
          onSurface: ink,
          error: const Color(0xFF9B2C2C),
        ),
        textTheme: const TextTheme(
          headlineSmall: TextStyle(
            fontSize: 27,
            height: 1.2,
            fontWeight: FontWeight.w800,
            color: ink,
          ),
          titleLarge: TextStyle(
            fontSize: 21,
            fontWeight: FontWeight.w800,
            color: ink,
          ),
          bodyLarge: TextStyle(fontSize: 17, height: 1.45, color: ink),
          bodyMedium: TextStyle(fontSize: 15, height: 1.4, color: ink),
        ),
        filledButtonTheme: FilledButtonThemeData(
          style: FilledButton.styleFrom(
            minimumSize: const Size(56, 56),
            textStyle:
                const TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
            shape:
                RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          ),
        ),
        outlinedButtonTheme: OutlinedButtonThemeData(
          style: OutlinedButton.styleFrom(
            minimumSize: const Size(52, 52),
            textStyle:
                const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
            shape:
                RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
            side: const BorderSide(color: teal, width: 1.5),
          ),
        ),
        cardTheme: CardTheme(
          color: Colors.white,
          elevation: 0,
          margin: EdgeInsets.zero,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
            side: const BorderSide(color: Color(0xFFE0E7E2)),
          ),
        ),
      ),
      home: const HomeShell(),
    );
  }
}

class HomeShell extends StatefulWidget {
  const HomeShell({super.key});

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int _tab = 0;
  final _homeKey = GlobalKey<HomePageState>();

  void _openVoice({bool sample = false}) {
    Navigator.of(context)
        .push(
          MaterialPageRoute<void>(
            builder: (_) => VoicePage(sampleDemo: sample),
            fullscreenDialog: true,
          ),
        )
        .then((_) => _homeKey.currentState?.refresh());
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: IndexedStack(
          index: _tab,
          children: [
            HomePage(
              key: _homeKey,
              onRecord: () => _openVoice(),
              onSample: () => _openVoice(sample: true),
            ),
            const SettingsPage(),
          ],
        ),
      ),
      floatingActionButton: FloatingActionButton.large(
        heroTag: 'record',
        tooltip: 'Record a conversation',
        onPressed: () => _openVoice(),
        backgroundColor: const Color(0xFF006D68),
        foregroundColor: Colors.white,
        child: const Icon(Icons.mic, size: 34),
      ),
      floatingActionButtonLocation: FloatingActionButtonLocation.centerDocked,
      bottomNavigationBar: BottomAppBar(
        height: 76,
        color: Colors.white,
        shape: const CircularNotchedRectangle(),
        notchMargin: 8,
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceAround,
          children: [
            _NavButton(
              icon: Icons.home_outlined,
              label: 'Home',
              selected: _tab == 0,
              onTap: () {
                setState(() => _tab = 0);
                _homeKey.currentState?.refresh();
              },
            ),
            const SizedBox(width: 72),
            _NavButton(
              icon: Icons.settings_outlined,
              label: 'Settings',
              selected: _tab == 1,
              onTap: () => setState(() => _tab = 1),
            ),
          ],
        ),
      ),
    );
  }
}

class _NavButton extends StatelessWidget {
  const _NavButton({
    required this.icon,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final color = selected ? const Color(0xFF006D68) : const Color(0xFF40545D);
    return TextButton(
      onPressed: onTap,
      style: TextButton.styleFrom(foregroundColor: color),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 20),
          Text(label,
              style: const TextStyle(
                  fontSize: 11, height: 1, fontWeight: FontWeight.w700)),
        ],
      ),
    );
  }
}
