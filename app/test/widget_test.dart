import 'package:drift/native.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:suno_dobara/core/providers.dart';
import 'package:suno_dobara/data/app_database.dart';
import 'package:suno_dobara/main.dart';
import 'package:suno_dobara/models/action_item.dart';

void main() {
  testWidgets('home explains the app and offers the recording action',
      (tester) async {
    final database = AppDatabase(NativeDatabase.memory());
    await tester.pumpWidget(
      ProviderScope(
        overrides: [databaseProvider.overrideWithValue(database)],
        child: const SunoDobaraApp(),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('SunoDobara'), findsOneWidget);
    expect(find.text('Remember a conversation'), findsOneWidget);
    expect(find.text('Try a sample conversation'), findsOneWidget);

    await tester.pumpWidget(const SizedBox.shrink());
    await database.close();
  });

  test('saved conversations and actions can be loaded again', () async {
    final database = AppDatabase(NativeDatabase.memory());
    await database.saveConversation(
      transcript: 'Blood test next Monday.',
      summary: 'A doctor visit.',
      language: 'en',
      sampleMode: false,
      items: const [
        ActionItem(
          id: 'blood-test',
          category: 'deadline',
          displayText: 'Confirm the blood test date.',
          spokenText: 'Ask whether Monday means the 30th.',
          status: ActionStatus.unclear,
          sourcePhrase: 'next Monday',
          risk: 'Time-sensitive test',
        ),
      ],
    );

    final recent = await database.recentConversations();
    final actions = await database.actionsForConversation(recent.single.id);
    expect(recent.single.transcript, 'Blood test next Monday.');
    expect(actions.single.id, 'blood-test');
    expect(actions.single.spokenText, 'Ask whether Monday means the 30th.');
    expect(actions.single.sourcePhrase, 'next Monday');
    expect(actions.single.risk, 'Time-sensitive test');
    await database.close();
  });
}
