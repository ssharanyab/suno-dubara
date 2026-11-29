enum ActionStatus { clear, unclear, missing, conflicting }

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
        category: json['category'] as String,
        status: ActionStatus.values.byName(json['status'] as String),
        displayText: json['display_text'] as String,
        spokenText:
            json['spoken_text'] as String? ?? json['display_text'] as String,
        sourcePhrase: json['source_phrase'] as String?,
        date: json['date'] as String?,
        time: json['time'] as String?,
        amount: json['amount'] as String?,
        risk: json['risk'] as String?,
      );

  final String id;
  final String category;
  final ActionStatus status;
  final String displayText;
  final String spokenText;
  final String? sourcePhrase;
  final String? date;
  final String? time;
  final String? amount;
  final String? risk;

  Map<String, dynamic> toJson() => {
        'id': id,
        'category': category,
        'status': status.name,
        'display_text': displayText,
        'spoken_text': spokenText,
        'source_phrase': sourcePhrase,
        'date': date,
        'time': time,
        'amount': amount,
        'risk': risk,
      };
}
