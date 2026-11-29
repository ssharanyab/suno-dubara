import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/providers.dart';
import '../../data/app_database.dart';
import '../summary/summary_page.dart';

class HomePage extends ConsumerStatefulWidget {
  const HomePage({
    super.key,
    required this.onRecord,
    required this.onSample,
  });

  final VoidCallback onRecord;
  final VoidCallback onSample;

  @override
  ConsumerState<HomePage> createState() => HomePageState();
}

class HomePageState extends ConsumerState<HomePage> {
  late Future<List<SavedConversation>> _recent;
  late Future<List<SavedActionItem>> _actions;

  @override
  void initState() {
    super.initState();
    reload();
  }

  void reload() {
    final database = ref.read(databaseProvider);
    _recent = database.recentConversations();
    _actions = database.upcomingActions();
  }

  void refresh() => setState(reload);

  @override
  Widget build(BuildContext context) {
    final database = ref.watch(databaseProvider);
    return FutureBuilder<List<Object>>(
      future: Future.wait<Object>([_recent, _actions]),
      builder: (context, snapshot) {
        final recent = snapshot.hasData
            ? snapshot.data![0] as List<SavedConversation>
            : <SavedConversation>[];
        final actions = snapshot.hasData
            ? snapshot.data![1] as List<SavedActionItem>
            : <SavedActionItem>[];
        return Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 720),
            child: ListView(
              padding: const EdgeInsets.fromLTRB(22, 24, 22, 110),
              children: [
                Row(
                  children: [
                    Container(
                      width: 48,
                      height: 48,
                      decoration: const BoxDecoration(
                        color: Color(0xFFDCEDE8),
                        shape: BoxShape.circle,
                      ),
                      child:
                          const Icon(Icons.hearing, color: Color(0xFF006D68)),
                    ),
                    const SizedBox(width: 12),
                    const Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('SunoDobara',
                              style: TextStyle(
                                  fontSize: 20, fontWeight: FontWeight.w800)),
                          Text('Hear It. Understand It. Get It Right.',
                              style: TextStyle(fontSize: 13)),
                        ],
                      ),
                    ),
                    IconButton(
                      tooltip: 'Refresh saved conversations',
                      onPressed: refresh,
                      icon: const Icon(Icons.refresh),
                    ),
                  ],
                ),
                const SizedBox(height: 30),
                Text('Your conversations, remembered.',
                    style: Theme.of(context).textTheme.headlineSmall),
                const SizedBox(height: 10),
                const Text(
                  'Tell us what you heard. We’ll help you keep track of what matters.',
                  style: TextStyle(fontSize: 17, height: 1.45),
                ),
                const SizedBox(height: 24),
                FilledButton.icon(
                  onPressed: widget.onRecord,
                  icon: const Icon(Icons.mic),
                  label: const Text('Remember a conversation'),
                ),
                const SizedBox(height: 12),
                if (!snapshot.hasData)
                  const Padding(
                    padding: EdgeInsets.all(24),
                    child: Center(child: CircularProgressIndicator()),
                  )
                else if (recent.isEmpty)
                  _EmptyState(onSample: widget.onSample)
                else ...[
                  const SizedBox(height: 24),
                  _SectionTitle(
                    title: 'Upcoming actions',
                    trailing: TextButton(
                      onPressed: () => _showAll(context, database),
                      child: const Text('See all pages'),
                    ),
                  ),
                  if (actions.isEmpty)
                    const Card(
                      child: Padding(
                        padding: EdgeInsets.all(18),
                        child: Text(
                            'No confirmed upcoming actions yet. Unclear details stay unresolved.'),
                      ),
                    )
                  else
                    ...actions.map((action) => _ActionCard(item: action)),
                  const SizedBox(height: 24),
                  _SectionTitle(
                    title: 'Recent conversations',
                    trailing: TextButton(
                      onPressed: () => _showAll(context, database),
                      child: const Text('See all pages'),
                    ),
                  ),
                  ...recent.map(
                    (conversation) => Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: _ConversationCard(
                        conversation: conversation,
                        onTap: () =>
                            _openSaved(context, database, conversation),
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        );
      },
    );
  }

  Future<void> _openSaved(
    BuildContext context,
    AppDatabase database,
    SavedConversation conversation,
  ) async {
    final items = await database.actionsForConversation(conversation.id);
    if (!context.mounted) return;
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => SummaryPage(
          title: conversation.summary,
          transcript: conversation.transcript,
          language: conversation.language,
          sampleMode: conversation.sampleMode,
          items: items
              .map((item) => {
                    'id': item.id,
                    'category': item.category,
                    'status': item.status,
                    'display_text': item.displayText,
                    'spoken_text': item.spokenText,
                    'source_phrase': item.sourcePhrase,
                    'date': item.actionDate,
                    'time': item.actionTime,
                    'amount': item.amount,
                    'risk': item.risk,
                  })
              .toList(),
        ),
      ),
    );
  }

  Future<void> _showAll(BuildContext context, AppDatabase database) async {
    final conversations = await database.allConversations();
    if (!context.mounted) return;
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (context) => SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(18),
          shrinkWrap: true,
          children: [
            Text('All pages', style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 10),
            if (conversations.isEmpty)
              const Text('Your saved conversations will appear here.')
            else
              ...conversations.map(
                (item) => ListTile(
                  leading: const Icon(Icons.chat_bubble_outline),
                  title: Text(item.summary),
                  subtitle: Text(
                      item.createdAt.toLocal().toString().split('.').first),
                  trailing: item.sampleMode
                      ? const Chip(label: Text('Sample'))
                      : null,
                  onTap: () {
                    Navigator.pop(context);
                    _openSaved(context, database, item);
                  },
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _EmptyState extends StatelessWidget {
  const _EmptyState({required this.onSample});

  final VoidCallback onSample;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(22),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Icon(Icons.lightbulb_outline,
                size: 30, color: Color(0xFF006D68)),
            const SizedBox(height: 12),
            Text('Start with a conversation',
                style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 8),
            const Text(
              'When a doctor, family member, or caregiver shares something important, tap the microphone and tell it back in your own words.',
            ),
            const SizedBox(height: 16),
            OutlinedButton.icon(
              onPressed: onSample,
              icon: const Icon(Icons.play_circle_outline),
              label: const Text('Try a sample conversation'),
            ),
            const SizedBox(height: 10),
            const Text(
              'Sample details are only an example and are not medical advice.',
              style: TextStyle(color: Color(0xFF40545D), fontSize: 13),
            ),
          ],
        ),
      ),
    );
  }
}

class _ActionCard extends StatelessWidget {
  const _ActionCard({required this.item});

  final SavedActionItem item;

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 8),
        leading: const CircleAvatar(
          backgroundColor: Color(0xFFFFE9CF),
          child: Icon(Icons.event, color: Color(0xFF7C4300)),
        ),
        title: Text(item.displayText,
            style: const TextStyle(fontWeight: FontWeight.w700)),
        subtitle: Text(item.actionDate ?? 'Date not confirmed'),
        trailing: const Chip(label: Text('Remembered')),
      ),
    );
  }
}

class _ConversationCard extends StatelessWidget {
  const _ConversationCard({required this.conversation, required this.onTap});

  final SavedConversation conversation;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: ListTile(
        onTap: onTap,
        contentPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 6),
        leading: const CircleAvatar(
          backgroundColor: Color(0xFFE9E9F7),
          child: Icon(Icons.forum_outlined, color: Color(0xFF34346D)),
        ),
        title: Text(conversation.summary,
            maxLines: 2, overflow: TextOverflow.ellipsis),
        subtitle:
            Text(conversation.createdAt.toLocal().toString().split('.').first),
        trailing: conversation.sampleMode
            ? const Chip(label: Text('Sample'))
            : const Icon(Icons.chevron_right),
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle({required this.title, required this.trailing});

  final String title;
  final Widget trailing;

  @override
  Widget build(BuildContext context) => Row(
        children: [
          Expanded(
              child:
                  Text(title, style: Theme.of(context).textTheme.titleLarge)),
          trailing,
        ],
      );
}
