import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/providers.dart';

class SettingsPage extends ConsumerStatefulWidget {
  const SettingsPage({super.key});

  @override
  ConsumerState<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends ConsumerState<SettingsPage> {
  @override
  Widget build(BuildContext context) {
    final voiceReplies = ref.watch(voiceRepliesProvider);
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 720),
        child: ListView(
          padding: const EdgeInsets.fromLTRB(22, 30, 22, 24),
          children: [
            Text('Settings', style: Theme.of(context).textTheme.headlineSmall),
            const SizedBox(height: 8),
            const Text('Make SunoDobara comfortable for you.'),
            const SizedBox(height: 24),
            Card(
              child: SwitchListTile(
                contentPadding:
                    const EdgeInsets.symmetric(horizontal: 18, vertical: 8),
                value: voiceReplies,
                onChanged: (value) =>
                    ref.read(voiceRepliesProvider.notifier).state = value,
                title: const Text('Speak questions aloud',
                    style: TextStyle(fontWeight: FontWeight.w700)),
                subtitle:
                    const Text('Use your browser’s voice when available.'),
                secondary: const Icon(Icons.record_voice_over),
              ),
            ),
            const SizedBox(height: 12),
            const Card(
              child: ListTile(
                contentPadding: EdgeInsets.all(18),
                leading: Icon(Icons.notifications_active_outlined),
                title: Text('Reminder times',
                    style: TextStyle(fontWeight: FontWeight.w700)),
                subtitle: Text(
                  'Suggested: the day before at 7:00 PM and the same day at 9:00 AM. '
                  'Scheduling, snooze, and reminders to ask are not enabled in this demo. '
                  'Browser notifications are not supported while this app is closed.',
                ),
              ),
            ),
            const SizedBox(height: 12),
            const Card(
              child: ListTile(
                contentPadding: EdgeInsets.all(18),
                leading: Icon(Icons.verified_user_outlined),
                title: Text('Your privacy',
                    style: TextStyle(fontWeight: FontWeight.w700)),
                subtitle: Text(
                  'Conversations are saved in this browser on this device. '
                  'Audio and transcript text are sent to Google Gemini. On the free tier, Google may use submitted content to improve its products and services. '
                  'Do not record sensitive, confidential, or personal information. Delete All clears local records only.',
                ),
              ),
            ),
            const SizedBox(height: 24),
            OutlinedButton.icon(
              onPressed: () => _deleteAll(context),
              icon: const Icon(Icons.delete_outline),
              label: const Text('Delete all saved conversations'),
              style: OutlinedButton.styleFrom(
                foregroundColor: const Color(0xFF9B2C2C),
                side: const BorderSide(color: Color(0xFF9B2C2C)),
              ),
            ),
            const SizedBox(height: 12),
            const Text(
              'Medicines need confirmation from a healthcare professional. '
              'For an emergency in India, call 112.',
              style: TextStyle(fontSize: 14, height: 1.45),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _deleteAll(BuildContext context) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete every saved conversation?'),
        content: const Text(
            'This cannot be undone. Audio recordings are not saved.'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Keep them')),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            style: FilledButton.styleFrom(
                backgroundColor: const Color(0xFF9B2C2C)),
            child: const Text('Delete all'),
          ),
        ],
      ),
    );
    if (confirmed != true || !context.mounted) return;
    await ref.read(databaseProvider).deleteAll();
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('All saved conversations deleted.')),
    );
  }
}
