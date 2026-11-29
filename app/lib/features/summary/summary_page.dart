import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

class SummaryPage extends StatelessWidget {
  const SummaryPage({
    super.key,
    required this.title,
    required this.transcript,
    required this.language,
    required this.sampleMode,
    required this.items,
  });

  final String title;
  final String transcript;
  final String language;
  final bool sampleMode;
  final List<Map<String, dynamic>> items;

  @override
  Widget build(BuildContext context) {
    final clearCount = items.where((item) => item['status'] == 'clear').length;
    final unresolved = items.length - clearCount;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Conversation summary'),
        backgroundColor: const Color(0xFFF7F7F1),
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 700),
          child: ListView(
            padding: const EdgeInsets.all(22),
            children: [
              if (sampleMode)
                const Chip(
                  avatar: Icon(Icons.science_outlined, size: 18),
                  label: Text('Sample mode — example only'),
                  backgroundColor: Color(0xFFFFE9CF),
                ),
              Text(title, style: Theme.of(context).textTheme.headlineSmall),
              const SizedBox(height: 10),
              Text(
                '$clearCount remembered · $unresolved unresolved',
                style:
                    const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 18),
              if (items.isEmpty)
                const Card(
                  child: Padding(
                    padding: EdgeInsets.all(18),
                    child: Text(
                        'Saved as a note. No clear action was identified.'),
                  ),
                )
              else
                ...items.map(
                  (item) => Card(
                    margin: const EdgeInsets.only(bottom: 10),
                    child: ListTile(
                      contentPadding: const EdgeInsets.all(16),
                      leading: Icon(
                        item['status'] == 'clear'
                            ? Icons.check_circle_outline
                            : Icons.help_outline,
                        color: item['status'] == 'clear'
                            ? const Color(0xFF006D68)
                            : const Color(0xFF7C4300),
                      ),
                      title: Text(
                        item['display_text'] as String? ?? '',
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                      subtitle: Padding(
                        padding: const EdgeInsets.only(top: 6),
                        child: Text(
                          [
                            if (item['date'] != null) 'Date: ${item['date']}',
                            if (item['time'] != null) 'Time: ${item['time']}',
                            if (item['source_phrase'] != null)
                              'You said: “${item['source_phrase']}”',
                          ].join('\n'),
                        ),
                      ),
                      trailing: Chip(
                        label: Text(item['status'] == 'clear'
                            ? 'Remembered'
                            : 'Unresolved'),
                      ),
                    ),
                  ),
                ),
              const SizedBox(height: 14),
              Card(
                child: ExpansionTile(
                  leading: const Icon(Icons.notes),
                  title: const Text('Original transcript'),
                  childrenPadding: const EdgeInsets.fromLTRB(18, 0, 18, 18),
                  children: [
                    Align(
                        alignment: Alignment.centerLeft,
                        child: SelectableText(transcript))
                  ],
                ),
              ),
              const SizedBox(height: 16),
              FilledButton.icon(
                onPressed: () =>
                    _copyWithConsent(context, clearCount, unresolved),
                icon: const Icon(Icons.copy),
                label: const Text('Copy summary'),
              ),
              const SizedBox(height: 8),
              OutlinedButton.icon(
                onPressed: () =>
                    Navigator.of(context).popUntil((route) => route.isFirst),
                icon: const Icon(Icons.home_outlined),
                label: const Text('Back to Home'),
              ),
              const SizedBox(height: 20),
              const Text(
                'Remembered, not verified. Confirm medicine instructions with a healthcare professional. '
                'Browser notifications are unsupported while the app is closed.',
                style: TextStyle(
                    fontSize: 13, height: 1.45, color: Color(0xFF40545D)),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _copyWithConsent(
    BuildContext context,
    int clearCount,
    int unresolved,
  ) async {
    final consent = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Copy this summary?'),
        content: const Text(
          'The summary and remembered details will be copied to your clipboard. '
          'Only share it with someone you trust.',
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Cancel')),
          FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Copy')),
        ],
      ),
    );
    if (consent != true) return;
    final summary = StringBuffer()
      ..writeln(title)
      ..writeln('$clearCount remembered · $unresolved unresolved')
      ..writeln();
    for (final item in items) {
      summary.writeln('- ${item['display_text']} (${item['status']})');
      if (item['source_phrase'] != null) {
        summary.writeln('  You said: “${item['source_phrase']}”');
      }
    }
    summary
      ..writeln()
      ..writeln('Original words: $transcript')
      ..writeln('Remembered, not verified.');
    await Clipboard.setData(ClipboardData(text: summary.toString()));
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Summary copied.')),
    );
  }
}
