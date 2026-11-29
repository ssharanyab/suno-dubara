// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'app_database.dart';

// ignore_for_file: type=lint
class $SavedConversationsTable extends SavedConversations
    with TableInfo<$SavedConversationsTable, SavedConversation> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $SavedConversationsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
      'id', aliasedName, false,
      hasAutoIncrement: true,
      type: DriftSqlType.int,
      requiredDuringInsert: false,
      defaultConstraints:
          GeneratedColumn.constraintIsAlways('PRIMARY KEY AUTOINCREMENT'));
  static const VerificationMeta _transcriptMeta =
      const VerificationMeta('transcript');
  @override
  late final GeneratedColumn<String> transcript = GeneratedColumn<String>(
      'transcript', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _summaryMeta =
      const VerificationMeta('summary');
  @override
  late final GeneratedColumn<String> summary = GeneratedColumn<String>(
      'summary', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _languageMeta =
      const VerificationMeta('language');
  @override
  late final GeneratedColumn<String> language = GeneratedColumn<String>(
      'language', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _sampleModeMeta =
      const VerificationMeta('sampleMode');
  @override
  late final GeneratedColumn<bool> sampleMode = GeneratedColumn<bool>(
      'sample_mode', aliasedName, false,
      type: DriftSqlType.bool,
      requiredDuringInsert: false,
      defaultConstraints:
          GeneratedColumn.constraintIsAlways('CHECK ("sample_mode" IN (0, 1))'),
      defaultValue: const Constant(false));
  static const VerificationMeta _createdAtMeta =
      const VerificationMeta('createdAt');
  @override
  late final GeneratedColumn<DateTime> createdAt = GeneratedColumn<DateTime>(
      'created_at', aliasedName, false,
      type: DriftSqlType.dateTime,
      requiredDuringInsert: false,
      clientDefault: DateTime.now);
  @override
  List<GeneratedColumn> get $columns =>
      [id, transcript, summary, language, sampleMode, createdAt];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'saved_conversations';
  @override
  VerificationContext validateIntegrity(Insertable<SavedConversation> instance,
      {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('transcript')) {
      context.handle(
          _transcriptMeta,
          transcript.isAcceptableOrUnknown(
              data['transcript']!, _transcriptMeta));
    } else if (isInserting) {
      context.missing(_transcriptMeta);
    }
    if (data.containsKey('summary')) {
      context.handle(_summaryMeta,
          summary.isAcceptableOrUnknown(data['summary']!, _summaryMeta));
    } else if (isInserting) {
      context.missing(_summaryMeta);
    }
    if (data.containsKey('language')) {
      context.handle(_languageMeta,
          language.isAcceptableOrUnknown(data['language']!, _languageMeta));
    } else if (isInserting) {
      context.missing(_languageMeta);
    }
    if (data.containsKey('sample_mode')) {
      context.handle(
          _sampleModeMeta,
          sampleMode.isAcceptableOrUnknown(
              data['sample_mode']!, _sampleModeMeta));
    }
    if (data.containsKey('created_at')) {
      context.handle(_createdAtMeta,
          createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta));
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  SavedConversation map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return SavedConversation(
      id: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}id'])!,
      transcript: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}transcript'])!,
      summary: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}summary'])!,
      language: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}language'])!,
      sampleMode: attachedDatabase.typeMapping
          .read(DriftSqlType.bool, data['${effectivePrefix}sample_mode'])!,
      createdAt: attachedDatabase.typeMapping
          .read(DriftSqlType.dateTime, data['${effectivePrefix}created_at'])!,
    );
  }

  @override
  $SavedConversationsTable createAlias(String alias) {
    return $SavedConversationsTable(attachedDatabase, alias);
  }
}

class SavedConversation extends DataClass
    implements Insertable<SavedConversation> {
  final int id;
  final String transcript;
  final String summary;
  final String language;
  final bool sampleMode;
  final DateTime createdAt;
  const SavedConversation(
      {required this.id,
      required this.transcript,
      required this.summary,
      required this.language,
      required this.sampleMode,
      required this.createdAt});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['transcript'] = Variable<String>(transcript);
    map['summary'] = Variable<String>(summary);
    map['language'] = Variable<String>(language);
    map['sample_mode'] = Variable<bool>(sampleMode);
    map['created_at'] = Variable<DateTime>(createdAt);
    return map;
  }

  SavedConversationsCompanion toCompanion(bool nullToAbsent) {
    return SavedConversationsCompanion(
      id: Value(id),
      transcript: Value(transcript),
      summary: Value(summary),
      language: Value(language),
      sampleMode: Value(sampleMode),
      createdAt: Value(createdAt),
    );
  }

  factory SavedConversation.fromJson(Map<String, dynamic> json,
      {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return SavedConversation(
      id: serializer.fromJson<int>(json['id']),
      transcript: serializer.fromJson<String>(json['transcript']),
      summary: serializer.fromJson<String>(json['summary']),
      language: serializer.fromJson<String>(json['language']),
      sampleMode: serializer.fromJson<bool>(json['sampleMode']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'transcript': serializer.toJson<String>(transcript),
      'summary': serializer.toJson<String>(summary),
      'language': serializer.toJson<String>(language),
      'sampleMode': serializer.toJson<bool>(sampleMode),
      'createdAt': serializer.toJson<DateTime>(createdAt),
    };
  }

  SavedConversation copyWith(
          {int? id,
          String? transcript,
          String? summary,
          String? language,
          bool? sampleMode,
          DateTime? createdAt}) =>
      SavedConversation(
        id: id ?? this.id,
        transcript: transcript ?? this.transcript,
        summary: summary ?? this.summary,
        language: language ?? this.language,
        sampleMode: sampleMode ?? this.sampleMode,
        createdAt: createdAt ?? this.createdAt,
      );
  SavedConversation copyWithCompanion(SavedConversationsCompanion data) {
    return SavedConversation(
      id: data.id.present ? data.id.value : this.id,
      transcript:
          data.transcript.present ? data.transcript.value : this.transcript,
      summary: data.summary.present ? data.summary.value : this.summary,
      language: data.language.present ? data.language.value : this.language,
      sampleMode:
          data.sampleMode.present ? data.sampleMode.value : this.sampleMode,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('SavedConversation(')
          ..write('id: $id, ')
          ..write('transcript: $transcript, ')
          ..write('summary: $summary, ')
          ..write('language: $language, ')
          ..write('sampleMode: $sampleMode, ')
          ..write('createdAt: $createdAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode =>
      Object.hash(id, transcript, summary, language, sampleMode, createdAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is SavedConversation &&
          other.id == this.id &&
          other.transcript == this.transcript &&
          other.summary == this.summary &&
          other.language == this.language &&
          other.sampleMode == this.sampleMode &&
          other.createdAt == this.createdAt);
}

class SavedConversationsCompanion extends UpdateCompanion<SavedConversation> {
  final Value<int> id;
  final Value<String> transcript;
  final Value<String> summary;
  final Value<String> language;
  final Value<bool> sampleMode;
  final Value<DateTime> createdAt;
  const SavedConversationsCompanion({
    this.id = const Value.absent(),
    this.transcript = const Value.absent(),
    this.summary = const Value.absent(),
    this.language = const Value.absent(),
    this.sampleMode = const Value.absent(),
    this.createdAt = const Value.absent(),
  });
  SavedConversationsCompanion.insert({
    this.id = const Value.absent(),
    required String transcript,
    required String summary,
    required String language,
    this.sampleMode = const Value.absent(),
    this.createdAt = const Value.absent(),
  })  : transcript = Value(transcript),
        summary = Value(summary),
        language = Value(language);
  static Insertable<SavedConversation> custom({
    Expression<int>? id,
    Expression<String>? transcript,
    Expression<String>? summary,
    Expression<String>? language,
    Expression<bool>? sampleMode,
    Expression<DateTime>? createdAt,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (transcript != null) 'transcript': transcript,
      if (summary != null) 'summary': summary,
      if (language != null) 'language': language,
      if (sampleMode != null) 'sample_mode': sampleMode,
      if (createdAt != null) 'created_at': createdAt,
    });
  }

  SavedConversationsCompanion copyWith(
      {Value<int>? id,
      Value<String>? transcript,
      Value<String>? summary,
      Value<String>? language,
      Value<bool>? sampleMode,
      Value<DateTime>? createdAt}) {
    return SavedConversationsCompanion(
      id: id ?? this.id,
      transcript: transcript ?? this.transcript,
      summary: summary ?? this.summary,
      language: language ?? this.language,
      sampleMode: sampleMode ?? this.sampleMode,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (transcript.present) {
      map['transcript'] = Variable<String>(transcript.value);
    }
    if (summary.present) {
      map['summary'] = Variable<String>(summary.value);
    }
    if (language.present) {
      map['language'] = Variable<String>(language.value);
    }
    if (sampleMode.present) {
      map['sample_mode'] = Variable<bool>(sampleMode.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<DateTime>(createdAt.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('SavedConversationsCompanion(')
          ..write('id: $id, ')
          ..write('transcript: $transcript, ')
          ..write('summary: $summary, ')
          ..write('language: $language, ')
          ..write('sampleMode: $sampleMode, ')
          ..write('createdAt: $createdAt')
          ..write(')'))
        .toString();
  }
}

class $SavedActionItemsTable extends SavedActionItems
    with TableInfo<$SavedActionItemsTable, SavedActionItem> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $SavedActionItemsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
      'id', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _conversationIdMeta =
      const VerificationMeta('conversationId');
  @override
  late final GeneratedColumn<int> conversationId = GeneratedColumn<int>(
      'conversation_id', aliasedName, false,
      type: DriftSqlType.int,
      requiredDuringInsert: true,
      defaultConstraints: GeneratedColumn.constraintIsAlways(
          'REFERENCES saved_conversations (id) ON DELETE CASCADE'));
  static const VerificationMeta _categoryMeta =
      const VerificationMeta('category');
  @override
  late final GeneratedColumn<String> category = GeneratedColumn<String>(
      'category', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _displayTextMeta =
      const VerificationMeta('displayText');
  @override
  late final GeneratedColumn<String> displayText = GeneratedColumn<String>(
      'display_text', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _spokenTextMeta =
      const VerificationMeta('spokenText');
  @override
  late final GeneratedColumn<String> spokenText = GeneratedColumn<String>(
      'spoken_text', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: false,
      defaultValue: const Constant(''));
  static const VerificationMeta _statusMeta = const VerificationMeta('status');
  @override
  late final GeneratedColumn<String> status = GeneratedColumn<String>(
      'status', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _sourcePhraseMeta =
      const VerificationMeta('sourcePhrase');
  @override
  late final GeneratedColumn<String> sourcePhrase = GeneratedColumn<String>(
      'source_phrase', aliasedName, true,
      type: DriftSqlType.string, requiredDuringInsert: false);
  static const VerificationMeta _actionDateMeta =
      const VerificationMeta('actionDate');
  @override
  late final GeneratedColumn<String> actionDate = GeneratedColumn<String>(
      'action_date', aliasedName, true,
      type: DriftSqlType.string, requiredDuringInsert: false);
  static const VerificationMeta _actionTimeMeta =
      const VerificationMeta('actionTime');
  @override
  late final GeneratedColumn<String> actionTime = GeneratedColumn<String>(
      'action_time', aliasedName, true,
      type: DriftSqlType.string, requiredDuringInsert: false);
  static const VerificationMeta _amountMeta = const VerificationMeta('amount');
  @override
  late final GeneratedColumn<String> amount = GeneratedColumn<String>(
      'amount', aliasedName, true,
      type: DriftSqlType.string, requiredDuringInsert: false);
  static const VerificationMeta _riskMeta = const VerificationMeta('risk');
  @override
  late final GeneratedColumn<String> risk = GeneratedColumn<String>(
      'risk', aliasedName, true,
      type: DriftSqlType.string, requiredDuringInsert: false);
  @override
  List<GeneratedColumn> get $columns => [
        id,
        conversationId,
        category,
        displayText,
        spokenText,
        status,
        sourcePhrase,
        actionDate,
        actionTime,
        amount,
        risk
      ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'saved_action_items';
  @override
  VerificationContext validateIntegrity(Insertable<SavedActionItem> instance,
      {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('conversation_id')) {
      context.handle(
          _conversationIdMeta,
          conversationId.isAcceptableOrUnknown(
              data['conversation_id']!, _conversationIdMeta));
    } else if (isInserting) {
      context.missing(_conversationIdMeta);
    }
    if (data.containsKey('category')) {
      context.handle(_categoryMeta,
          category.isAcceptableOrUnknown(data['category']!, _categoryMeta));
    } else if (isInserting) {
      context.missing(_categoryMeta);
    }
    if (data.containsKey('display_text')) {
      context.handle(
          _displayTextMeta,
          displayText.isAcceptableOrUnknown(
              data['display_text']!, _displayTextMeta));
    } else if (isInserting) {
      context.missing(_displayTextMeta);
    }
    if (data.containsKey('spoken_text')) {
      context.handle(
          _spokenTextMeta,
          spokenText.isAcceptableOrUnknown(
              data['spoken_text']!, _spokenTextMeta));
    }
    if (data.containsKey('status')) {
      context.handle(_statusMeta,
          status.isAcceptableOrUnknown(data['status']!, _statusMeta));
    } else if (isInserting) {
      context.missing(_statusMeta);
    }
    if (data.containsKey('source_phrase')) {
      context.handle(
          _sourcePhraseMeta,
          sourcePhrase.isAcceptableOrUnknown(
              data['source_phrase']!, _sourcePhraseMeta));
    }
    if (data.containsKey('action_date')) {
      context.handle(
          _actionDateMeta,
          actionDate.isAcceptableOrUnknown(
              data['action_date']!, _actionDateMeta));
    }
    if (data.containsKey('action_time')) {
      context.handle(
          _actionTimeMeta,
          actionTime.isAcceptableOrUnknown(
              data['action_time']!, _actionTimeMeta));
    }
    if (data.containsKey('amount')) {
      context.handle(_amountMeta,
          amount.isAcceptableOrUnknown(data['amount']!, _amountMeta));
    }
    if (data.containsKey('risk')) {
      context.handle(
          _riskMeta, risk.isAcceptableOrUnknown(data['risk']!, _riskMeta));
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  SavedActionItem map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return SavedActionItem(
      id: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}id'])!,
      conversationId: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}conversation_id'])!,
      category: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}category'])!,
      displayText: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}display_text'])!,
      spokenText: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}spoken_text'])!,
      status: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}status'])!,
      sourcePhrase: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}source_phrase']),
      actionDate: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}action_date']),
      actionTime: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}action_time']),
      amount: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}amount']),
      risk: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}risk']),
    );
  }

  @override
  $SavedActionItemsTable createAlias(String alias) {
    return $SavedActionItemsTable(attachedDatabase, alias);
  }
}

class SavedActionItem extends DataClass implements Insertable<SavedActionItem> {
  final String id;
  final int conversationId;
  final String category;
  final String displayText;
  final String spokenText;
  final String status;
  final String? sourcePhrase;
  final String? actionDate;
  final String? actionTime;
  final String? amount;
  final String? risk;
  const SavedActionItem(
      {required this.id,
      required this.conversationId,
      required this.category,
      required this.displayText,
      required this.spokenText,
      required this.status,
      this.sourcePhrase,
      this.actionDate,
      this.actionTime,
      this.amount,
      this.risk});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['conversation_id'] = Variable<int>(conversationId);
    map['category'] = Variable<String>(category);
    map['display_text'] = Variable<String>(displayText);
    map['spoken_text'] = Variable<String>(spokenText);
    map['status'] = Variable<String>(status);
    if (!nullToAbsent || sourcePhrase != null) {
      map['source_phrase'] = Variable<String>(sourcePhrase);
    }
    if (!nullToAbsent || actionDate != null) {
      map['action_date'] = Variable<String>(actionDate);
    }
    if (!nullToAbsent || actionTime != null) {
      map['action_time'] = Variable<String>(actionTime);
    }
    if (!nullToAbsent || amount != null) {
      map['amount'] = Variable<String>(amount);
    }
    if (!nullToAbsent || risk != null) {
      map['risk'] = Variable<String>(risk);
    }
    return map;
  }

  SavedActionItemsCompanion toCompanion(bool nullToAbsent) {
    return SavedActionItemsCompanion(
      id: Value(id),
      conversationId: Value(conversationId),
      category: Value(category),
      displayText: Value(displayText),
      spokenText: Value(spokenText),
      status: Value(status),
      sourcePhrase: sourcePhrase == null && nullToAbsent
          ? const Value.absent()
          : Value(sourcePhrase),
      actionDate: actionDate == null && nullToAbsent
          ? const Value.absent()
          : Value(actionDate),
      actionTime: actionTime == null && nullToAbsent
          ? const Value.absent()
          : Value(actionTime),
      amount:
          amount == null && nullToAbsent ? const Value.absent() : Value(amount),
      risk: risk == null && nullToAbsent ? const Value.absent() : Value(risk),
    );
  }

  factory SavedActionItem.fromJson(Map<String, dynamic> json,
      {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return SavedActionItem(
      id: serializer.fromJson<String>(json['id']),
      conversationId: serializer.fromJson<int>(json['conversationId']),
      category: serializer.fromJson<String>(json['category']),
      displayText: serializer.fromJson<String>(json['displayText']),
      spokenText: serializer.fromJson<String>(json['spokenText']),
      status: serializer.fromJson<String>(json['status']),
      sourcePhrase: serializer.fromJson<String?>(json['sourcePhrase']),
      actionDate: serializer.fromJson<String?>(json['actionDate']),
      actionTime: serializer.fromJson<String?>(json['actionTime']),
      amount: serializer.fromJson<String?>(json['amount']),
      risk: serializer.fromJson<String?>(json['risk']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'conversationId': serializer.toJson<int>(conversationId),
      'category': serializer.toJson<String>(category),
      'displayText': serializer.toJson<String>(displayText),
      'spokenText': serializer.toJson<String>(spokenText),
      'status': serializer.toJson<String>(status),
      'sourcePhrase': serializer.toJson<String?>(sourcePhrase),
      'actionDate': serializer.toJson<String?>(actionDate),
      'actionTime': serializer.toJson<String?>(actionTime),
      'amount': serializer.toJson<String?>(amount),
      'risk': serializer.toJson<String?>(risk),
    };
  }

  SavedActionItem copyWith(
          {String? id,
          int? conversationId,
          String? category,
          String? displayText,
          String? spokenText,
          String? status,
          Value<String?> sourcePhrase = const Value.absent(),
          Value<String?> actionDate = const Value.absent(),
          Value<String?> actionTime = const Value.absent(),
          Value<String?> amount = const Value.absent(),
          Value<String?> risk = const Value.absent()}) =>
      SavedActionItem(
        id: id ?? this.id,
        conversationId: conversationId ?? this.conversationId,
        category: category ?? this.category,
        displayText: displayText ?? this.displayText,
        spokenText: spokenText ?? this.spokenText,
        status: status ?? this.status,
        sourcePhrase:
            sourcePhrase.present ? sourcePhrase.value : this.sourcePhrase,
        actionDate: actionDate.present ? actionDate.value : this.actionDate,
        actionTime: actionTime.present ? actionTime.value : this.actionTime,
        amount: amount.present ? amount.value : this.amount,
        risk: risk.present ? risk.value : this.risk,
      );
  SavedActionItem copyWithCompanion(SavedActionItemsCompanion data) {
    return SavedActionItem(
      id: data.id.present ? data.id.value : this.id,
      conversationId: data.conversationId.present
          ? data.conversationId.value
          : this.conversationId,
      category: data.category.present ? data.category.value : this.category,
      displayText:
          data.displayText.present ? data.displayText.value : this.displayText,
      spokenText:
          data.spokenText.present ? data.spokenText.value : this.spokenText,
      status: data.status.present ? data.status.value : this.status,
      sourcePhrase: data.sourcePhrase.present
          ? data.sourcePhrase.value
          : this.sourcePhrase,
      actionDate:
          data.actionDate.present ? data.actionDate.value : this.actionDate,
      actionTime:
          data.actionTime.present ? data.actionTime.value : this.actionTime,
      amount: data.amount.present ? data.amount.value : this.amount,
      risk: data.risk.present ? data.risk.value : this.risk,
    );
  }

  @override
  String toString() {
    return (StringBuffer('SavedActionItem(')
          ..write('id: $id, ')
          ..write('conversationId: $conversationId, ')
          ..write('category: $category, ')
          ..write('displayText: $displayText, ')
          ..write('spokenText: $spokenText, ')
          ..write('status: $status, ')
          ..write('sourcePhrase: $sourcePhrase, ')
          ..write('actionDate: $actionDate, ')
          ..write('actionTime: $actionTime, ')
          ..write('amount: $amount, ')
          ..write('risk: $risk')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, conversationId, category, displayText,
      spokenText, status, sourcePhrase, actionDate, actionTime, amount, risk);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is SavedActionItem &&
          other.id == this.id &&
          other.conversationId == this.conversationId &&
          other.category == this.category &&
          other.displayText == this.displayText &&
          other.spokenText == this.spokenText &&
          other.status == this.status &&
          other.sourcePhrase == this.sourcePhrase &&
          other.actionDate == this.actionDate &&
          other.actionTime == this.actionTime &&
          other.amount == this.amount &&
          other.risk == this.risk);
}

class SavedActionItemsCompanion extends UpdateCompanion<SavedActionItem> {
  final Value<String> id;
  final Value<int> conversationId;
  final Value<String> category;
  final Value<String> displayText;
  final Value<String> spokenText;
  final Value<String> status;
  final Value<String?> sourcePhrase;
  final Value<String?> actionDate;
  final Value<String?> actionTime;
  final Value<String?> amount;
  final Value<String?> risk;
  final Value<int> rowid;
  const SavedActionItemsCompanion({
    this.id = const Value.absent(),
    this.conversationId = const Value.absent(),
    this.category = const Value.absent(),
    this.displayText = const Value.absent(),
    this.spokenText = const Value.absent(),
    this.status = const Value.absent(),
    this.sourcePhrase = const Value.absent(),
    this.actionDate = const Value.absent(),
    this.actionTime = const Value.absent(),
    this.amount = const Value.absent(),
    this.risk = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  SavedActionItemsCompanion.insert({
    required String id,
    required int conversationId,
    required String category,
    required String displayText,
    this.spokenText = const Value.absent(),
    required String status,
    this.sourcePhrase = const Value.absent(),
    this.actionDate = const Value.absent(),
    this.actionTime = const Value.absent(),
    this.amount = const Value.absent(),
    this.risk = const Value.absent(),
    this.rowid = const Value.absent(),
  })  : id = Value(id),
        conversationId = Value(conversationId),
        category = Value(category),
        displayText = Value(displayText),
        status = Value(status);
  static Insertable<SavedActionItem> custom({
    Expression<String>? id,
    Expression<int>? conversationId,
    Expression<String>? category,
    Expression<String>? displayText,
    Expression<String>? spokenText,
    Expression<String>? status,
    Expression<String>? sourcePhrase,
    Expression<String>? actionDate,
    Expression<String>? actionTime,
    Expression<String>? amount,
    Expression<String>? risk,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (conversationId != null) 'conversation_id': conversationId,
      if (category != null) 'category': category,
      if (displayText != null) 'display_text': displayText,
      if (spokenText != null) 'spoken_text': spokenText,
      if (status != null) 'status': status,
      if (sourcePhrase != null) 'source_phrase': sourcePhrase,
      if (actionDate != null) 'action_date': actionDate,
      if (actionTime != null) 'action_time': actionTime,
      if (amount != null) 'amount': amount,
      if (risk != null) 'risk': risk,
      if (rowid != null) 'rowid': rowid,
    });
  }

  SavedActionItemsCompanion copyWith(
      {Value<String>? id,
      Value<int>? conversationId,
      Value<String>? category,
      Value<String>? displayText,
      Value<String>? spokenText,
      Value<String>? status,
      Value<String?>? sourcePhrase,
      Value<String?>? actionDate,
      Value<String?>? actionTime,
      Value<String?>? amount,
      Value<String?>? risk,
      Value<int>? rowid}) {
    return SavedActionItemsCompanion(
      id: id ?? this.id,
      conversationId: conversationId ?? this.conversationId,
      category: category ?? this.category,
      displayText: displayText ?? this.displayText,
      spokenText: spokenText ?? this.spokenText,
      status: status ?? this.status,
      sourcePhrase: sourcePhrase ?? this.sourcePhrase,
      actionDate: actionDate ?? this.actionDate,
      actionTime: actionTime ?? this.actionTime,
      amount: amount ?? this.amount,
      risk: risk ?? this.risk,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (conversationId.present) {
      map['conversation_id'] = Variable<int>(conversationId.value);
    }
    if (category.present) {
      map['category'] = Variable<String>(category.value);
    }
    if (displayText.present) {
      map['display_text'] = Variable<String>(displayText.value);
    }
    if (spokenText.present) {
      map['spoken_text'] = Variable<String>(spokenText.value);
    }
    if (status.present) {
      map['status'] = Variable<String>(status.value);
    }
    if (sourcePhrase.present) {
      map['source_phrase'] = Variable<String>(sourcePhrase.value);
    }
    if (actionDate.present) {
      map['action_date'] = Variable<String>(actionDate.value);
    }
    if (actionTime.present) {
      map['action_time'] = Variable<String>(actionTime.value);
    }
    if (amount.present) {
      map['amount'] = Variable<String>(amount.value);
    }
    if (risk.present) {
      map['risk'] = Variable<String>(risk.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('SavedActionItemsCompanion(')
          ..write('id: $id, ')
          ..write('conversationId: $conversationId, ')
          ..write('category: $category, ')
          ..write('displayText: $displayText, ')
          ..write('spokenText: $spokenText, ')
          ..write('status: $status, ')
          ..write('sourcePhrase: $sourcePhrase, ')
          ..write('actionDate: $actionDate, ')
          ..write('actionTime: $actionTime, ')
          ..write('amount: $amount, ')
          ..write('risk: $risk, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

abstract class _$AppDatabase extends GeneratedDatabase {
  _$AppDatabase(QueryExecutor e) : super(e);
  $AppDatabaseManager get managers => $AppDatabaseManager(this);
  late final $SavedConversationsTable savedConversations =
      $SavedConversationsTable(this);
  late final $SavedActionItemsTable savedActionItems =
      $SavedActionItemsTable(this);
  @override
  Iterable<TableInfo<Table, Object?>> get allTables =>
      allSchemaEntities.whereType<TableInfo<Table, Object?>>();
  @override
  List<DatabaseSchemaEntity> get allSchemaEntities =>
      [savedConversations, savedActionItems];
  @override
  StreamQueryUpdateRules get streamUpdateRules => const StreamQueryUpdateRules(
        [
          WritePropagation(
            on: TableUpdateQuery.onTableName('saved_conversations',
                limitUpdateKind: UpdateKind.delete),
            result: [
              TableUpdate('saved_action_items', kind: UpdateKind.delete),
            ],
          ),
        ],
      );
}

typedef $$SavedConversationsTableCreateCompanionBuilder
    = SavedConversationsCompanion Function({
  Value<int> id,
  required String transcript,
  required String summary,
  required String language,
  Value<bool> sampleMode,
  Value<DateTime> createdAt,
});
typedef $$SavedConversationsTableUpdateCompanionBuilder
    = SavedConversationsCompanion Function({
  Value<int> id,
  Value<String> transcript,
  Value<String> summary,
  Value<String> language,
  Value<bool> sampleMode,
  Value<DateTime> createdAt,
});

final class $$SavedConversationsTableReferences extends BaseReferences<
    _$AppDatabase, $SavedConversationsTable, SavedConversation> {
  $$SavedConversationsTableReferences(
      super.$_db, super.$_table, super.$_typedResult);

  static MultiTypedResultKey<$SavedActionItemsTable, List<SavedActionItem>>
      _savedActionItemsRefsTable(_$AppDatabase db) =>
          MultiTypedResultKey.fromTable(db.savedActionItems,
              aliasName: $_aliasNameGenerator(db.savedConversations.id,
                  db.savedActionItems.conversationId));

  $$SavedActionItemsTableProcessedTableManager get savedActionItemsRefs {
    final manager = $$SavedActionItemsTableTableManager(
            $_db, $_db.savedActionItems)
        .filter((f) => f.conversationId.id.sqlEquals($_itemColumn<int>('id')!));

    final cache =
        $_typedResult.readTableOrNull(_savedActionItemsRefsTable($_db));
    return ProcessedTableManager(
        manager.$state.copyWith(prefetchedData: cache));
  }
}

class $$SavedConversationsTableFilterComposer
    extends Composer<_$AppDatabase, $SavedConversationsTable> {
  $$SavedConversationsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(
      column: $table.id, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get transcript => $composableBuilder(
      column: $table.transcript, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get summary => $composableBuilder(
      column: $table.summary, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get language => $composableBuilder(
      column: $table.language, builder: (column) => ColumnFilters(column));

  ColumnFilters<bool> get sampleMode => $composableBuilder(
      column: $table.sampleMode, builder: (column) => ColumnFilters(column));

  ColumnFilters<DateTime> get createdAt => $composableBuilder(
      column: $table.createdAt, builder: (column) => ColumnFilters(column));

  Expression<bool> savedActionItemsRefs(
      Expression<bool> Function($$SavedActionItemsTableFilterComposer f) f) {
    final $$SavedActionItemsTableFilterComposer composer = $composerBuilder(
        composer: this,
        getCurrentColumn: (t) => t.id,
        referencedTable: $db.savedActionItems,
        getReferencedColumn: (t) => t.conversationId,
        builder: (joinBuilder,
                {$addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer}) =>
            $$SavedActionItemsTableFilterComposer(
              $db: $db,
              $table: $db.savedActionItems,
              $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
              joinBuilder: joinBuilder,
              $removeJoinBuilderFromRootComposer:
                  $removeJoinBuilderFromRootComposer,
            ));
    return f(composer);
  }
}

class $$SavedConversationsTableOrderingComposer
    extends Composer<_$AppDatabase, $SavedConversationsTable> {
  $$SavedConversationsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(
      column: $table.id, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get transcript => $composableBuilder(
      column: $table.transcript, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get summary => $composableBuilder(
      column: $table.summary, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get language => $composableBuilder(
      column: $table.language, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<bool> get sampleMode => $composableBuilder(
      column: $table.sampleMode, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<DateTime> get createdAt => $composableBuilder(
      column: $table.createdAt, builder: (column) => ColumnOrderings(column));
}

class $$SavedConversationsTableAnnotationComposer
    extends Composer<_$AppDatabase, $SavedConversationsTable> {
  $$SavedConversationsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get transcript => $composableBuilder(
      column: $table.transcript, builder: (column) => column);

  GeneratedColumn<String> get summary =>
      $composableBuilder(column: $table.summary, builder: (column) => column);

  GeneratedColumn<String> get language =>
      $composableBuilder(column: $table.language, builder: (column) => column);

  GeneratedColumn<bool> get sampleMode => $composableBuilder(
      column: $table.sampleMode, builder: (column) => column);

  GeneratedColumn<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  Expression<T> savedActionItemsRefs<T extends Object>(
      Expression<T> Function($$SavedActionItemsTableAnnotationComposer a) f) {
    final $$SavedActionItemsTableAnnotationComposer composer = $composerBuilder(
        composer: this,
        getCurrentColumn: (t) => t.id,
        referencedTable: $db.savedActionItems,
        getReferencedColumn: (t) => t.conversationId,
        builder: (joinBuilder,
                {$addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer}) =>
            $$SavedActionItemsTableAnnotationComposer(
              $db: $db,
              $table: $db.savedActionItems,
              $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
              joinBuilder: joinBuilder,
              $removeJoinBuilderFromRootComposer:
                  $removeJoinBuilderFromRootComposer,
            ));
    return f(composer);
  }
}

class $$SavedConversationsTableTableManager extends RootTableManager<
    _$AppDatabase,
    $SavedConversationsTable,
    SavedConversation,
    $$SavedConversationsTableFilterComposer,
    $$SavedConversationsTableOrderingComposer,
    $$SavedConversationsTableAnnotationComposer,
    $$SavedConversationsTableCreateCompanionBuilder,
    $$SavedConversationsTableUpdateCompanionBuilder,
    (SavedConversation, $$SavedConversationsTableReferences),
    SavedConversation,
    PrefetchHooks Function({bool savedActionItemsRefs})> {
  $$SavedConversationsTableTableManager(
      _$AppDatabase db, $SavedConversationsTable table)
      : super(TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$SavedConversationsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$SavedConversationsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$SavedConversationsTableAnnotationComposer(
                  $db: db, $table: table),
          updateCompanionCallback: ({
            Value<int> id = const Value.absent(),
            Value<String> transcript = const Value.absent(),
            Value<String> summary = const Value.absent(),
            Value<String> language = const Value.absent(),
            Value<bool> sampleMode = const Value.absent(),
            Value<DateTime> createdAt = const Value.absent(),
          }) =>
              SavedConversationsCompanion(
            id: id,
            transcript: transcript,
            summary: summary,
            language: language,
            sampleMode: sampleMode,
            createdAt: createdAt,
          ),
          createCompanionCallback: ({
            Value<int> id = const Value.absent(),
            required String transcript,
            required String summary,
            required String language,
            Value<bool> sampleMode = const Value.absent(),
            Value<DateTime> createdAt = const Value.absent(),
          }) =>
              SavedConversationsCompanion.insert(
            id: id,
            transcript: transcript,
            summary: summary,
            language: language,
            sampleMode: sampleMode,
            createdAt: createdAt,
          ),
          withReferenceMapper: (p0) => p0
              .map((e) => (
                    e.readTable(table),
                    $$SavedConversationsTableReferences(db, table, e)
                  ))
              .toList(),
          prefetchHooksCallback: ({savedActionItemsRefs = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [
                if (savedActionItemsRefs) db.savedActionItems
              ],
              addJoins: null,
              getPrefetchedDataCallback: (items) async {
                return [
                  if (savedActionItemsRefs)
                    await $_getPrefetchedData<SavedConversation,
                            $SavedConversationsTable, SavedActionItem>(
                        currentTable: table,
                        referencedTable: $$SavedConversationsTableReferences
                            ._savedActionItemsRefsTable(db),
                        managerFromTypedResult: (p0) =>
                            $$SavedConversationsTableReferences(db, table, p0)
                                .savedActionItemsRefs,
                        referencedItemsForCurrentItem:
                            (item, referencedItems) => referencedItems
                                .where((e) => e.conversationId == item.id),
                        typedResults: items)
                ];
              },
            );
          },
        ));
}

typedef $$SavedConversationsTableProcessedTableManager = ProcessedTableManager<
    _$AppDatabase,
    $SavedConversationsTable,
    SavedConversation,
    $$SavedConversationsTableFilterComposer,
    $$SavedConversationsTableOrderingComposer,
    $$SavedConversationsTableAnnotationComposer,
    $$SavedConversationsTableCreateCompanionBuilder,
    $$SavedConversationsTableUpdateCompanionBuilder,
    (SavedConversation, $$SavedConversationsTableReferences),
    SavedConversation,
    PrefetchHooks Function({bool savedActionItemsRefs})>;
typedef $$SavedActionItemsTableCreateCompanionBuilder
    = SavedActionItemsCompanion Function({
  required String id,
  required int conversationId,
  required String category,
  required String displayText,
  Value<String> spokenText,
  required String status,
  Value<String?> sourcePhrase,
  Value<String?> actionDate,
  Value<String?> actionTime,
  Value<String?> amount,
  Value<String?> risk,
  Value<int> rowid,
});
typedef $$SavedActionItemsTableUpdateCompanionBuilder
    = SavedActionItemsCompanion Function({
  Value<String> id,
  Value<int> conversationId,
  Value<String> category,
  Value<String> displayText,
  Value<String> spokenText,
  Value<String> status,
  Value<String?> sourcePhrase,
  Value<String?> actionDate,
  Value<String?> actionTime,
  Value<String?> amount,
  Value<String?> risk,
  Value<int> rowid,
});

final class $$SavedActionItemsTableReferences extends BaseReferences<
    _$AppDatabase, $SavedActionItemsTable, SavedActionItem> {
  $$SavedActionItemsTableReferences(
      super.$_db, super.$_table, super.$_typedResult);

  static $SavedConversationsTable _conversationIdTable(_$AppDatabase db) =>
      db.savedConversations.createAlias($_aliasNameGenerator(
          db.savedActionItems.conversationId, db.savedConversations.id));

  $$SavedConversationsTableProcessedTableManager get conversationId {
    final $_column = $_itemColumn<int>('conversation_id')!;

    final manager =
        $$SavedConversationsTableTableManager($_db, $_db.savedConversations)
            .filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_conversationIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
        manager.$state.copyWith(prefetchedData: [item]));
  }
}

class $$SavedActionItemsTableFilterComposer
    extends Composer<_$AppDatabase, $SavedActionItemsTable> {
  $$SavedActionItemsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
      column: $table.id, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get category => $composableBuilder(
      column: $table.category, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get displayText => $composableBuilder(
      column: $table.displayText, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get spokenText => $composableBuilder(
      column: $table.spokenText, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get status => $composableBuilder(
      column: $table.status, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get sourcePhrase => $composableBuilder(
      column: $table.sourcePhrase, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get actionDate => $composableBuilder(
      column: $table.actionDate, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get actionTime => $composableBuilder(
      column: $table.actionTime, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get amount => $composableBuilder(
      column: $table.amount, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get risk => $composableBuilder(
      column: $table.risk, builder: (column) => ColumnFilters(column));

  $$SavedConversationsTableFilterComposer get conversationId {
    final $$SavedConversationsTableFilterComposer composer = $composerBuilder(
        composer: this,
        getCurrentColumn: (t) => t.conversationId,
        referencedTable: $db.savedConversations,
        getReferencedColumn: (t) => t.id,
        builder: (joinBuilder,
                {$addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer}) =>
            $$SavedConversationsTableFilterComposer(
              $db: $db,
              $table: $db.savedConversations,
              $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
              joinBuilder: joinBuilder,
              $removeJoinBuilderFromRootComposer:
                  $removeJoinBuilderFromRootComposer,
            ));
    return composer;
  }
}

class $$SavedActionItemsTableOrderingComposer
    extends Composer<_$AppDatabase, $SavedActionItemsTable> {
  $$SavedActionItemsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
      column: $table.id, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get category => $composableBuilder(
      column: $table.category, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get displayText => $composableBuilder(
      column: $table.displayText, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get spokenText => $composableBuilder(
      column: $table.spokenText, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get status => $composableBuilder(
      column: $table.status, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get sourcePhrase => $composableBuilder(
      column: $table.sourcePhrase,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get actionDate => $composableBuilder(
      column: $table.actionDate, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get actionTime => $composableBuilder(
      column: $table.actionTime, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get amount => $composableBuilder(
      column: $table.amount, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get risk => $composableBuilder(
      column: $table.risk, builder: (column) => ColumnOrderings(column));

  $$SavedConversationsTableOrderingComposer get conversationId {
    final $$SavedConversationsTableOrderingComposer composer = $composerBuilder(
        composer: this,
        getCurrentColumn: (t) => t.conversationId,
        referencedTable: $db.savedConversations,
        getReferencedColumn: (t) => t.id,
        builder: (joinBuilder,
                {$addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer}) =>
            $$SavedConversationsTableOrderingComposer(
              $db: $db,
              $table: $db.savedConversations,
              $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
              joinBuilder: joinBuilder,
              $removeJoinBuilderFromRootComposer:
                  $removeJoinBuilderFromRootComposer,
            ));
    return composer;
  }
}

class $$SavedActionItemsTableAnnotationComposer
    extends Composer<_$AppDatabase, $SavedActionItemsTable> {
  $$SavedActionItemsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get category =>
      $composableBuilder(column: $table.category, builder: (column) => column);

  GeneratedColumn<String> get displayText => $composableBuilder(
      column: $table.displayText, builder: (column) => column);

  GeneratedColumn<String> get spokenText => $composableBuilder(
      column: $table.spokenText, builder: (column) => column);

  GeneratedColumn<String> get status =>
      $composableBuilder(column: $table.status, builder: (column) => column);

  GeneratedColumn<String> get sourcePhrase => $composableBuilder(
      column: $table.sourcePhrase, builder: (column) => column);

  GeneratedColumn<String> get actionDate => $composableBuilder(
      column: $table.actionDate, builder: (column) => column);

  GeneratedColumn<String> get actionTime => $composableBuilder(
      column: $table.actionTime, builder: (column) => column);

  GeneratedColumn<String> get amount =>
      $composableBuilder(column: $table.amount, builder: (column) => column);

  GeneratedColumn<String> get risk =>
      $composableBuilder(column: $table.risk, builder: (column) => column);

  $$SavedConversationsTableAnnotationComposer get conversationId {
    final $$SavedConversationsTableAnnotationComposer composer =
        $composerBuilder(
            composer: this,
            getCurrentColumn: (t) => t.conversationId,
            referencedTable: $db.savedConversations,
            getReferencedColumn: (t) => t.id,
            builder: (joinBuilder,
                    {$addJoinBuilderToRootComposer,
                    $removeJoinBuilderFromRootComposer}) =>
                $$SavedConversationsTableAnnotationComposer(
                  $db: $db,
                  $table: $db.savedConversations,
                  $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
                  joinBuilder: joinBuilder,
                  $removeJoinBuilderFromRootComposer:
                      $removeJoinBuilderFromRootComposer,
                ));
    return composer;
  }
}

class $$SavedActionItemsTableTableManager extends RootTableManager<
    _$AppDatabase,
    $SavedActionItemsTable,
    SavedActionItem,
    $$SavedActionItemsTableFilterComposer,
    $$SavedActionItemsTableOrderingComposer,
    $$SavedActionItemsTableAnnotationComposer,
    $$SavedActionItemsTableCreateCompanionBuilder,
    $$SavedActionItemsTableUpdateCompanionBuilder,
    (SavedActionItem, $$SavedActionItemsTableReferences),
    SavedActionItem,
    PrefetchHooks Function({bool conversationId})> {
  $$SavedActionItemsTableTableManager(
      _$AppDatabase db, $SavedActionItemsTable table)
      : super(TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$SavedActionItemsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$SavedActionItemsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$SavedActionItemsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback: ({
            Value<String> id = const Value.absent(),
            Value<int> conversationId = const Value.absent(),
            Value<String> category = const Value.absent(),
            Value<String> displayText = const Value.absent(),
            Value<String> spokenText = const Value.absent(),
            Value<String> status = const Value.absent(),
            Value<String?> sourcePhrase = const Value.absent(),
            Value<String?> actionDate = const Value.absent(),
            Value<String?> actionTime = const Value.absent(),
            Value<String?> amount = const Value.absent(),
            Value<String?> risk = const Value.absent(),
            Value<int> rowid = const Value.absent(),
          }) =>
              SavedActionItemsCompanion(
            id: id,
            conversationId: conversationId,
            category: category,
            displayText: displayText,
            spokenText: spokenText,
            status: status,
            sourcePhrase: sourcePhrase,
            actionDate: actionDate,
            actionTime: actionTime,
            amount: amount,
            risk: risk,
            rowid: rowid,
          ),
          createCompanionCallback: ({
            required String id,
            required int conversationId,
            required String category,
            required String displayText,
            Value<String> spokenText = const Value.absent(),
            required String status,
            Value<String?> sourcePhrase = const Value.absent(),
            Value<String?> actionDate = const Value.absent(),
            Value<String?> actionTime = const Value.absent(),
            Value<String?> amount = const Value.absent(),
            Value<String?> risk = const Value.absent(),
            Value<int> rowid = const Value.absent(),
          }) =>
              SavedActionItemsCompanion.insert(
            id: id,
            conversationId: conversationId,
            category: category,
            displayText: displayText,
            spokenText: spokenText,
            status: status,
            sourcePhrase: sourcePhrase,
            actionDate: actionDate,
            actionTime: actionTime,
            amount: amount,
            risk: risk,
            rowid: rowid,
          ),
          withReferenceMapper: (p0) => p0
              .map((e) => (
                    e.readTable(table),
                    $$SavedActionItemsTableReferences(db, table, e)
                  ))
              .toList(),
          prefetchHooksCallback: ({conversationId = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [],
              addJoins: <
                  T extends TableManagerState<
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic>>(state) {
                if (conversationId) {
                  state = state.withJoin(
                    currentTable: table,
                    currentColumn: table.conversationId,
                    referencedTable: $$SavedActionItemsTableReferences
                        ._conversationIdTable(db),
                    referencedColumn: $$SavedActionItemsTableReferences
                        ._conversationIdTable(db)
                        .id,
                  ) as T;
                }

                return state;
              },
              getPrefetchedDataCallback: (items) async {
                return [];
              },
            );
          },
        ));
}

typedef $$SavedActionItemsTableProcessedTableManager = ProcessedTableManager<
    _$AppDatabase,
    $SavedActionItemsTable,
    SavedActionItem,
    $$SavedActionItemsTableFilterComposer,
    $$SavedActionItemsTableOrderingComposer,
    $$SavedActionItemsTableAnnotationComposer,
    $$SavedActionItemsTableCreateCompanionBuilder,
    $$SavedActionItemsTableUpdateCompanionBuilder,
    (SavedActionItem, $$SavedActionItemsTableReferences),
    SavedActionItem,
    PrefetchHooks Function({bool conversationId})>;

class $AppDatabaseManager {
  final _$AppDatabase _db;
  $AppDatabaseManager(this._db);
  $$SavedConversationsTableTableManager get savedConversations =>
      $$SavedConversationsTableTableManager(_db, _db.savedConversations);
  $$SavedActionItemsTableTableManager get savedActionItems =>
      $$SavedActionItemsTableTableManager(_db, _db.savedActionItems);
}
