import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/providers.dart';
import '../../core/theme.dart';

class SettingsPage extends ConsumerWidget {
  const SettingsPage({super.key});

  Future<void> _pickTime(BuildContext context, WidgetRef ref, String key, TimeOfDay current) async {
    final t = await showTimePicker(context: context, initialTime: current);
    if (t != null) await ref.read(databaseProvider).setSetting(key, timeKey(t));
  }

  Future<void> _deleteAll(BuildContext context, WidgetRef ref) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete all saved conversations?'),
        content: const Text(
            'Every conversation, action and reminder on this device will be permanently removed. '
            'This cannot be undone. Content already sent to Google Gemini is not affected.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            style: TextButton.styleFrom(foregroundColor: AppColors.danger),
            child: const Text('Delete all'),
          ),
        ],
      ),
    );
    if (ok != true) return;
    await ref.read(databaseProvider).deleteAll();
    if (context.mounted) {
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('All saved conversations were deleted.')));
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final prefs = ref.watch(prefsProvider).valueOrNull ?? const AppPrefs();
    final db = ref.read(databaseProvider);
    return ListView(
      padding: const EdgeInsets.fromLTRB(24, 32, 24, 120),
      children: [
        Text('Settings', style: Theme.of(context).textTheme.displaySmall),
        const SizedBox(height: 10),
        Text('Make SunoDobara comfortable for you', style: Theme.of(context).textTheme.bodyLarge),
        const SizedBox(height: 28),
        AppCard(
          child: Row(children: [
            const Icon(Icons.record_voice_over_outlined, size: 28, color: AppColors.secondary),
            const SizedBox(width: 16),
            const Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('Speak questions aloud', style: TextStyle(fontSize: 19, fontWeight: FontWeight.w600)),
                SizedBox(height: 4),
                Text('A natural voice reads each question and answer',
                    style: TextStyle(fontSize: 16, color: AppColors.muted)),
              ]),
            ),
            Transform.scale(
              scale: 1.2,
              child: Switch(
                value: prefs.voiceReplies,
                onChanged: (v) => db.setSetting('voice_replies', '$v'),
              ),
            ),
          ]),
        ),
        const SizedBox(height: 16),
        AppCard(
          child: Row(children: [
            const Icon(Icons.text_increase, size: 28, color: AppColors.secondary),
            const SizedBox(width: Space.l),
            const Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('Larger text', style: TextStyle(fontSize: 19, fontWeight: FontWeight.w600)),
                SizedBox(height: Space.xs),
                Text('Make every word on screen bigger', style: TextStyle(fontSize: 16, color: AppColors.secondary)),
              ]),
            ),
            Switch(value: prefs.largeText, onChanged: (v) => db.setSetting('large_text', '$v')),
          ]),
        ),
        const SizedBox(height: Space.l),
        AppCard(
          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Padding(
              padding: EdgeInsets.only(top: 2),
              child: Icon(Icons.notifications_active_outlined, size: 28, color: AppColors.secondary),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                const Text('Reminder times', style: TextStyle(fontSize: 19, fontWeight: FontWeight.w600)),
                const SizedBox(height: 4),
                const Text(
                  'Suggested: the day before at 7:00 PM and the same day at 9:00 AM. New saved actions use these '
                  'times; you can change each reminder on its summary.',
                  style: TextStyle(fontSize: 16, color: AppColors.muted, height: 1.4),
                ),
                const SizedBox(height: 12),
                Wrap(spacing: 10, runSpacing: 10, children: [
                  OutlinedButton.icon(
                    onPressed: () => _pickTime(context, ref, 'reminder_day_before', prefs.dayBefore),
                    icon: const Icon(Icons.nightlight_outlined),
                    label: Text('Day before · ${prefs.dayBefore.format(context)}'),
                  ),
                  OutlinedButton.icon(
                    onPressed: () => _pickTime(context, ref, 'reminder_same_day', prefs.sameDay),
                    icon: const Icon(Icons.wb_sunny_outlined),
                    label: Text('Same day · ${prefs.sameDay.format(context)}'),
                  ),
                ]),
                const SizedBox(height: 12),
                const Text(
                  'Reminders appear inside SunoDobara while it is open in your browser. Notifications are not '
                  'supported while this app or the browser is closed.',
                  style: TextStyle(fontSize: 16, color: AppColors.muted, height: 1.4),
                ),
              ]),
            ),
          ]),
        ),
        const SizedBox(height: 16),
        const AppCard(
          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Padding(
              padding: EdgeInsets.only(top: 2),
              child: Icon(Icons.verified_user_outlined, size: 28, color: AppColors.secondary),
            ),
            SizedBox(width: 16),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('Your privacy', style: TextStyle(fontSize: 19, fontWeight: FontWeight.w600)),
                SizedBox(height: 4),
                Text(
                  'Conversations are saved in this browser on this device. Audio and transcript text are sent to '
                  'Google Gemini. On the free tier, Google may use submitted content to improve its products and '
                  'services. Do not record sensitive, confidential, or personal information. Delete All clears '
                  'local records only.',
                  style: TextStyle(fontSize: 16, color: AppColors.muted, height: 1.45),
                ),
              ]),
            ),
          ]),
        ),
        const SizedBox(height: 24),
        SizedBox(
          height: 60,
          child: OutlinedButton.icon(
            onPressed: () => _deleteAll(context, ref),
            style: OutlinedButton.styleFrom(
              foregroundColor: AppColors.danger,
              side: const BorderSide(color: AppColors.danger, width: 1.6),
            ),
            icon: const Icon(Icons.delete_outline),
            label: const Text('Delete all saved conversations'),
          ),
        ),
        const SizedBox(height: 20),
        const Text(
          'Medicines need confirmation from a healthcare professional. For an emergency in India, call 112.',
          style: TextStyle(fontSize: 16, color: AppColors.muted),
        ),
      ],
    );
  }
}
