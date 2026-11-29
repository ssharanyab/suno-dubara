import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/providers.dart';
import '../../core/theme.dart';
import 'home_page.dart';

class AllActionsPage extends ConsumerWidget {
  const AllActionsPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final actions = ref.watch(allActionsProvider);
    return Scaffold(
      appBar: AppBar(
          backgroundColor: AppColors.background,
          title: const Text('All upcoming actions', style: TextStyle(fontWeight: FontWeight.w800))),
      body: actions.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (_, __) => const Center(child: Text('Could not load actions.')),
        data: (list) => list.isEmpty
            ? const Center(child: Text('No open actions.', style: TextStyle(fontSize: 18)))
            : ListView(
                padding: const EdgeInsets.all(24),
                children: [
                  const Text('Overdue first, then by date.',
                      style: TextStyle(fontSize: 16, color: AppColors.muted)),
                  const SizedBox(height: 12),
                  for (final a in list) UpcomingActionTile(item: a),
                ],
              ),
      ),
    );
  }
}

class AllConversationsPage extends ConsumerWidget {
  const AllConversationsPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final conversations = ref.watch(allConversationsProvider);
    return Scaffold(
      appBar: AppBar(
          backgroundColor: AppColors.background,
          title: const Text('All conversations', style: TextStyle(fontWeight: FontWeight.w800))),
      body: conversations.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (_, __) => const Center(child: Text('Could not load conversations.')),
        data: (list) => list.isEmpty
            ? const Center(child: Text('No conversations yet.', style: TextStyle(fontSize: 18)))
            : ListView(
                padding: const EdgeInsets.all(24),
                children: [for (final c in list) ConversationTile(conversation: c)],
              ),
      ),
    );
  }
}
