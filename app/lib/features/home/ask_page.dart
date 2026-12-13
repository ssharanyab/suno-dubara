import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/format.dart';
import '../../core/providers.dart';
import '../../core/theme.dart';
import '../../core/voice_lines.dart';
import '../../data/app_database.dart';
import '../../services/api_client.dart';
import '../common/voice_orb.dart';
import '../common/voice_session.dart';
import '../common/widgets.dart';
import '../summary/summary_page.dart';

/// "Ask your memory": a spoken question answered only from saved conversations.
class AskPage extends ConsumerStatefulWidget {
  const AskPage({super.key, required this.language});

  final String language;

  @override
  ConsumerState<AskPage> createState() => _AskPageState();
}

class _AskPageState extends ConsumerState<AskPage> {
  late final VoiceSession _voice =
      VoiceSession(api: ref.read(apiProvider), speech: ref.read(speechProvider));
  final _typed = TextEditingController();
  String? _question;
  AskAnswer? _answer;
  String? _error;
  Map<int, Conversation> _byId = {};

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _listen());
  }

  @override
  void dispose() {
    _voice.dispose();
    _typed.dispose();
    super.dispose();
  }

  Future<void> _listen() async {
    setState(() => _error = null);
    final heard = await _voice.listen();
    if (!mounted) return;
    if (heard == null) {
      setState(() => _error = 'Nothing heard. Tap the circle and ask again, or type below');
      return;
    }
    await _ask(heard);
  }

  Future<List<Map<String, dynamic>>> _records() async {
    final db = ref.read(databaseProvider);
    final conversations = (await db.watchConversations(limit: 20).first).where((c) => c.state != 'draft').toList();
    _byId = {for (final c in conversations) c.id: c};
    return [
      for (final c in conversations)
        {
          'id': c.id,
          'date': isoDate(c.createdAt),
          'summary': c.summary.length > 600 ? c.summary.substring(0, 600) : c.summary,
          'transcript': c.transcript.length > 1800 ? c.transcript.substring(0, 1800) : c.transcript,
          'actions': [
            for (final a in (await db.watchActionsFor(c.id).first).take(15))
              [a.displayText, if (a.actionDate != null) a.actionDate, if (a.actionTime != null) a.actionTime]
                  .join(' · ')
          ],
        }
    ];
  }

  Future<void> _ask(String question) async {
    final q = question.trim();
    if (q.isEmpty) return;
    setState(() {
      _question = q;
      _answer = null;
      _error = null;
    });
    try {
      final answer = await _voice.think(() async => ref.read(apiProvider).ask(
            question: q,
            language: widget.language,
            records: await _records(),
          ));
      if (!mounted) return;
      setState(() => _answer = answer);
      final spoken = answer.found && answer.spokenAnswer.isNotEmpty
          ? answer.spokenAnswer
          : VoiceLines(widget.language).askNotFound();
      if (currentPrefs(ref).voiceReplies) await _voice.say(spoken, widget.language);
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    }
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Scaffold(
      appBar: AppBar(title: const Text('Ask', style: TextStyle(fontSize: 19, fontWeight: FontWeight.w600))),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 640),
            child: ListenableBuilder(
              listenable: _voice,
              builder: (context, _) => ListView(
                padding: const EdgeInsets.fromLTRB(Space.l, Space.s, Space.l, Space.xxxl),
                children: [
                  Text('Ask about your conversations', style: text.headlineSmall),
                  const SizedBox(height: Space.s),
                  Text('For example: “Doctor ne kaunsi tablet bola tha?” or “Is hafte kya baaki hai?”',
                      style: text.bodySmall),
                  const SizedBox(height: Space.xl),
                  Center(
                    child: VoiceOrb(
                      phase: _voice.phase,
                      level: _voice.level,
                      size: 120,
                      onTap: _voice.phase == VoicePhase.idle ? _listen : _voice.tap,
                    ),
                  ),
                  if (_error != null) ...[
                    const SizedBox(height: Space.s),
                    Text(_error!, textAlign: TextAlign.center, style: text.bodySmall),
                  ],
                  if (_question != null) ...[
                    const SizedBox(height: Space.xl),
                    const Text('You asked', style: TextStyle(fontSize: 14, color: AppColors.muted)),
                    const SizedBox(height: 2),
                    Text('“$_question”', style: text.titleMedium),
                  ],
                  if (_answer != null) ...[
                    const SizedBox(height: Space.l),
                    _AnswerCard(answer: _answer!, conversations: _byId),
                  ],
                  const SizedBox(height: Space.xl),
                  TextField(
                    controller: _typed,
                    textInputAction: TextInputAction.search,
                    style: const TextStyle(fontSize: 18),
                    onSubmitted: (v) {
                      _ask(v);
                      _typed.clear();
                    },
                    decoration: InputDecoration(
                      labelText: 'Or type your question',
                      suffixIcon: IconButton(
                        tooltip: 'Ask',
                        icon: const Icon(Icons.send),
                        onPressed: () {
                          _ask(_typed.text);
                          _typed.clear();
                        },
                      ),
                    ),
                  ),
                  const SizedBox(height: Space.m),
                  Text('Your saved summaries are sent to Google Gemini to answer, then discarded by the server',
                      style: text.bodySmall),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _AnswerCard extends StatelessWidget {
  const _AnswerCard({required this.answer, required this.conversations});

  final AskAnswer answer;
  final Map<int, Conversation> conversations;

  @override
  Widget build(BuildContext context) {
    if (!answer.found) {
      return const AppCard(
        color: AppColors.amberSoft,
        borderColor: Colors.transparent,
        child: Row(children: [
          Icon(Icons.search_off, color: AppColors.amber),
          SizedBox(width: Space.m),
          Expanded(
            child: Text('I couldn’t find that in your saved conversations. I won’t guess',
                style: TextStyle(fontSize: 18, color: AppColors.amber)),
          ),
        ]),
      );
    }
    return AppCard(
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        if (answer.sampleMode) const SampleBanner(),
        if (answer.limitedMode) const LimitedBanner(),
        Text(answer.answer, style: Theme.of(context).textTheme.titleLarge),
        for (final (id, phrase) in answer.sources) ...[
          YouSaid(phrase),
          if (conversations[id] != null)
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton(
                onPressed: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(builder: (_) => SummaryPage(conversationId: id))),
                child: Text('Open conversation of ${friendlyDateTime(conversations[id]!.createdAt)}'),
              ),
            ),
        ],
        const TrustLine(),
      ]),
    );
  }
}
