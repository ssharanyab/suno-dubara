/// Data returned by the backend `/api/extract`, `/api/answer` and `/api/correct`.
library;

enum ItemStatus { clear, unclear, missing, conflicting }

ItemStatus parseStatus(String? value) => ItemStatus.values.firstWhere(
      (s) => s.name == value,
      orElse: () => ItemStatus.unclear,
    );

class ActionItem {
  const ActionItem({
    required this.id,
    required this.category,
    required this.status,
    required this.displayText,
    required this.spokenText,
    this.sourcePhrase,
    this.date,
    this.time,
    this.amount,
    this.risk,
  });

  factory ActionItem.fromJson(Map<String, dynamic> json) => ActionItem(
        id: json['id'] as String,
        category: (json['category'] as String?) ?? 'other',
        status: parseStatus(json['status'] as String?),
        displayText: json['display_text'] as String? ?? '',
        spokenText: json['spoken_text'] as String? ??
            json['display_text'] as String? ??
            '',
        sourcePhrase: json['source_phrase'] as String?,
        date: json['date'] as String?,
        time: json['time'] as String?,
        amount: json['amount'] as String?,
        risk: json['risk'] as String?,
      );

  final String id;
  final String category;
  final ItemStatus status;
  final String displayText;
  final String spokenText;
  final String? sourcePhrase;
  final String? date;
  final String? time;
  final String? amount;
  final String? risk;

  bool get isClear => status == ItemStatus.clear;
  bool get isMedicine => category.toLowerCase().contains('medic');

  Map<String, dynamic> toJson() => {
        'id': id,
        'category': category,
        'status': status.name,
        'source_phrase': sourcePhrase,
        'display_text': displayText,
        'spoken_text': spokenText,
        'date': date,
        'time': time,
        'amount': amount,
        'risk': risk,
      };
}

class ClarifyingQuestion {
  const ClarifyingQuestion({
    required this.itemId,
    required this.prompt,
    required this.sourcePhrase,
    this.choices = const [],
  });

  factory ClarifyingQuestion.fromJson(Map<String, dynamic> json) =>
      ClarifyingQuestion(
        itemId: json['item_id'] as String,
        prompt: json['prompt'] as String? ?? '',
        sourcePhrase: json['source_phrase'] as String? ?? '',
        choices: [
          for (final c in (json['choices'] as List?) ?? const []) c.toString()
        ],
      );

  final String itemId;
  final String prompt;
  final String sourcePhrase;
  final List<String> choices;

  Map<String, dynamic> toJson() => {
        'item_id': itemId,
        'prompt': prompt,
        'source_phrase': sourcePhrase,
        'choices': choices,
      };
}

class Extraction {
  const Extraction({
    required this.context,
    required this.emergency,
    required this.items,
    this.questions = const [],
    this.sampleMode = false,
  });

  factory Extraction.fromJson(Map<String, dynamic> json) => Extraction(
        context: json['context'] as String? ?? '',
        emergency: json['emergency'] as bool? ?? false,
        sampleMode: json['sample_mode'] as bool? ?? false,
        items: [
          for (final i in (json['items'] as List?) ?? const [])
            ActionItem.fromJson(i as Map<String, dynamic>)
        ],
        questions: [
          for (final q in (json['questions'] as List?) ?? const [])
            ClarifyingQuestion.fromJson(q as Map<String, dynamic>)
        ],
      );

  final String context;
  final bool emergency;
  final List<ActionItem> items;
  final List<ClarifyingQuestion> questions;
  final bool sampleMode;

  ActionItem? item(String id) {
    for (final i in items) {
      if (i.id == id) return i;
    }
    return null;
  }

  ClarifyingQuestion? questionFor(String itemId) {
    for (final q in questions) {
      if (q.itemId == itemId) return q;
    }
    return null;
  }

  int get unresolvedCount => items.where((i) => !i.isClear).length;

  Map<String, dynamic> toJson() => {
        'context': context,
        'emergency': emergency,
        'items': [for (final i in items) i.toJson()],
        'questions': [for (final q in questions) q.toJson()],
        'sample_mode': sampleMode,
      };
}

/// Preview / summary groups, in display order.
enum ActionGroup { toConfirm, toDo, toBring, payments, notes }

extension ActionGroupLabel on ActionGroup {
  String get label => switch (this) {
        ActionGroup.toConfirm => 'To Confirm',
        ActionGroup.toDo => 'To Do',
        ActionGroup.toBring => 'To Bring',
        ActionGroup.payments => 'Payments',
        ActionGroup.notes => 'Notes',
      };
}

ActionGroup groupFor({
  required String category,
  required ItemStatus status,
  String? amount,
  String? date,
}) {
  final c = category.toLowerCase();
  if (status != ItemStatus.clear) return ActionGroup.toConfirm;
  if (amount != null ||
      c.contains('money') ||
      c.contains('pay') ||
      c.contains('bill') ||
      c.contains('fee')) {
    return ActionGroup.payments;
  }
  if (c.contains('bring') ||
      c.contains('document') ||
      c.contains('carry') ||
      c.contains('item')) {
    return ActionGroup.toBring;
  }
  if ((c.contains('note') || c.contains('info') || c == 'other') &&
      date == null) {
    return ActionGroup.notes;
  }
  return ActionGroup.toDo;
}

String statusLabel(ItemStatus status) => switch (status) {
      ItemStatus.clear => 'Clear',
      ItemStatus.unclear => 'Needs checking',
      ItemStatus.missing => 'Missing detail',
      ItemStatus.conflicting => 'Conflicting',
    };
