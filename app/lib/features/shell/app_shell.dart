import 'dart:async';

import 'package:drift/drift.dart' show Value;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/providers.dart';
import '../../core/theme.dart';
import '../../data/app_database.dart';
import '../common/voice_orb.dart';
import '../home/home_page.dart';
import '../settings/settings_page.dart';
import '../summary/summary_page.dart';

/// Bottom bar with Home, the centre microphone, and Settings. Also shows due in-app reminders.
class AppShell extends ConsumerStatefulWidget {
  const AppShell({super.key, this.reminderInterval = const Duration(seconds: 20)});

  final Duration reminderInterval;

  @override
  ConsumerState<AppShell> createState() => _AppShellState();
}

class _AppShellState extends ConsumerState<AppShell> {
  int _tab = 0;
  Timer? _timer;
  bool _showing = false;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(widget.reminderInterval, (_) => _checkReminders());
    WidgetsBinding.instance.addPostFrameCallback((_) => _checkReminders());
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  Future<void> _checkReminders() async {
    if (_showing || !mounted) return;
    final db = ref.read(databaseProvider);
    final due = await db.dueReminders(DateTime.now());
    if (due.isEmpty || !mounted) return;
    final next = due.first;
    await db.markFired(next.reminder.id);
    _showing = true;
    final ask = next.reminder.kind == 'ask';
    if (!mounted) return;
    final choice = await showDialog<String>(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        icon: Icon(ask ? Icons.help_outline : Icons.alarm, size: 40, color: AppColors.teal),
        title: Text(ask ? 'Remember to ask' : 'Reminder'),
        content: Text(
          ask
              ? 'Ask about: “${next.action.sourcePhrase ?? next.action.displayText}”'
              : next.action.displayText,
          style: const TextStyle(fontSize: 19),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, 'open'), child: const Text('Open')),
          TextButton(onPressed: () => Navigator.pop(context, 'snooze'), child: const Text('Snooze 1 hour')),
          FilledButton(
              onPressed: () => Navigator.pop(context, ask ? 'ok' : 'done'),
              child: Text(ask ? 'OK' : 'Done')),
        ],
      ),
    );
    _showing = false;
    await _handle(db, next, choice);
  }

  Future<void> _handle(AppDatabase db, DueReminder r, String? choice) async {
    switch (choice) {
      case 'done':
        await db.updateAction(r.action.id, const SavedActionsCompanion(done: Value(true)));
      case 'snooze':
        await db.addReminder(r.action.id, DateTime.now().add(const Duration(hours: 1)),
            kind: r.reminder.kind);
      case 'open':
        if (mounted) {
          await Navigator.of(context).push(MaterialPageRoute<void>(
              builder: (_) => SummaryPage(conversationId: r.action.conversationId)));
        }
    }
    unawaited(_checkReminders());
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      extendBody: true,
      body: SafeArea(
        bottom: false,
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 720),
            child: IndexedStack(index: _tab, children: const [HomePage(), SettingsPage()]),
          ),
        ),
      ),
      bottomNavigationBar: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(Space.l, 0, Space.l, Space.m),
          child: Center(
            heightFactor: 1,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 520),
              child: SizedBox(
                height: 96,
                child: Stack(clipBehavior: Clip.none, alignment: Alignment.bottomCenter, children: [
                  AppCard(
                    radius: 40,
                    padding: const EdgeInsets.symmetric(horizontal: Space.l),
                    color: Colors.white.withValues(alpha: 0.62),
                    child: SizedBox(
                      height: 72,
                      child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                        _NavButton(
                            icon: Icons.home_outlined,
                            label: 'Home',
                            selected: _tab == 0,
                            onTap: () => setState(() => _tab = 0)),
                        _NavButton(
                            icon: Icons.settings_outlined,
                            label: 'Settings',
                            selected: _tab == 1,
                            onTap: () => setState(() => _tab = 1)),
                      ]),
                    ),
                  ),
                  Positioned(
                    top: -6,
                    child: Tooltip(
                      message: 'Remember a conversation',
                      child: Semantics(
                        button: true,
                        label: 'Remember a conversation',
                        child: VoiceOrb(
                          phase: VoicePhase.idle,
                          size: 68,
                          showLabel: false,
                          rings: false,
                          onTap: () => openVoice(context),
                        ),
                      ),
                    ),
                  ),
                ]),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _NavButton extends StatelessWidget {
  const _NavButton({required this.icon, required this.label, required this.selected, required this.onTap});

  final IconData icon;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final color = selected ? AppColors.teal : AppColors.secondary;
    return Semantics(
      selected: selected,
      button: true,
      label: label,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(Radii.control),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: Space.xl, vertical: Space.s),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Icon(selected ? _filled(icon) : icon, color: color, size: 26),
            const SizedBox(height: Space.xs),
            Text(label, style: TextStyle(color: color, fontSize: 15, fontWeight: selected ? FontWeight.w600 : FontWeight.w500)),
          ]),
        ),
      ),
    );
  }
}

IconData _filled(IconData icon) => switch (icon) {
      Icons.home_outlined => Icons.home,
      Icons.settings_outlined => Icons.settings,
      _ => icon,
    };
