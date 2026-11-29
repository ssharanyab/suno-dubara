// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'app_database.dart';

// ignore_for_file: type=lint
class $ConversationsTable extends Conversations
    with TableInfo<$ConversationsTable, Conversation> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $ConversationsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    hasAutoIncrement: true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'PRIMARY KEY AUTOINCREMENT',
    ),
  );
  static const VerificationMeta _createdAtMeta = const VerificationMeta(
    'createdAt',
  );
  @override
  late final GeneratedColumn<DateTime> createdAt = GeneratedColumn<DateTime>(
    'created_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
    clientDefault: DateTime.now,
  );
  static const VerificationMeta _stateMeta = const VerificationMeta('state');
  @override
  late final GeneratedColumn<String> state = GeneratedColumn<String>(
    'state',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('draft'),
  );
  static const VerificationMeta _originalTranscriptMeta =
      const VerificationMeta('originalTranscript');
  @override
  late final GeneratedColumn<String> originalTranscript =
      GeneratedColumn<String>(
        'original_transcript',
        aliasedName,
        false,
        type: DriftSqlType.string,
        requiredDuringInsert: true,
      );
  static const VerificationMeta _transcriptMeta = const VerificationMeta(
    'transcript',
  );
  @override
  late final GeneratedColumn<String> transcript = GeneratedColumn<String>(
    'transcript',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _languageMeta = const VerificationMeta(
    'language',
  );
  @override
  late final GeneratedColumn<String> language = GeneratedColumn<String>(
    'language',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('en'),
  );
  static const VerificationMeta _summaryMeta = const VerificationMeta(
    'summary',
  );
  @override
  late final GeneratedColumn<String> summary = GeneratedColumn<String>(
    'summary',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  static const VerificationMeta _emergencyMeta = const VerificationMeta(
    'emergency',
  );
  @override
  late final GeneratedColumn<bool> emergency = GeneratedColumn<bool>(
    'emergency',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("emergency" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _sampleModeMeta = const VerificationMeta(
    'sampleMode',
  );
  @override
  late final GeneratedColumn<bool> sampleMode = GeneratedColumn<bool>(
    'sample_mode',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("sample_mode" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _extractionJsonMeta = const VerificationMeta(
    'extractionJson',
  );
  @override
  late final GeneratedColumn<String> extractionJson = GeneratedColumn<String>(
    'extraction_json',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    createdAt,
    state,
    originalTranscript,
    transcript,
    language,
    summary,
    emergency,
    sampleMode,
    extractionJson,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'conversations';
  @override
  VerificationContext validateIntegrity(
    Insertable<Conversation> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('created_at')) {
      context.handle(
        _createdAtMeta,
        createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta),
      );
    }
    if (data.containsKey('state')) {
      context.handle(
        _stateMeta,
        state.isAcceptableOrUnknown(data['state']!, _stateMeta),
      );
    }
    if (data.containsKey('original_transcript')) {
      context.handle(
        _originalTranscriptMeta,
        originalTranscript.isAcceptableOrUnknown(
          data['original_transcript']!,
          _originalTranscriptMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_originalTranscriptMeta);
    }
    if (data.containsKey('transcript')) {
      context.handle(
        _transcriptMeta,
        transcript.isAcceptableOrUnknown(data['transcript']!, _transcriptMeta),
      );
    } else if (isInserting) {
      context.missing(_transcriptMeta);
    }
    if (data.containsKey('language')) {
      context.handle(
        _languageMeta,
        language.isAcceptableOrUnknown(data['language']!, _languageMeta),
      );
    }
    if (data.containsKey('summary')) {
      context.handle(
        _summaryMeta,
        summary.isAcceptableOrUnknown(data['summary']!, _summaryMeta),
      );
    }
    if (data.containsKey('emergency')) {
      context.handle(
        _emergencyMeta,
        emergency.isAcceptableOrUnknown(data['emergency']!, _emergencyMeta),
      );
    }
    if (data.containsKey('sample_mode')) {
      context.handle(
        _sampleModeMeta,
        sampleMode.isAcceptableOrUnknown(data['sample_mode']!, _sampleModeMeta),
      );
    }
    if (data.containsKey('extraction_json')) {
      context.handle(
        _extractionJsonMeta,
        extractionJson.isAcceptableOrUnknown(
          data['extraction_json']!,
          _extractionJsonMeta,
        ),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  Conversation map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return Conversation(
      id:
          attachedDatabase.typeMapping.read(
            DriftSqlType.int,
            data['${effectivePrefix}id'],
          )!,
      createdAt:
          attachedDatabase.typeMapping.read(
            DriftSqlType.dateTime,
            data['${effectivePrefix}created_at'],
          )!,
      state:
          attachedDatabase.typeMapping.read(
            DriftSqlType.string,
            data['${effectivePrefix}state'],
          )!,
      originalTranscript:
          attachedDatabase.typeMapping.read(
            DriftSqlType.string,
            data['${effectivePrefix}original_transcript'],
          )!,
      transcript:
          attachedDatabase.typeMapping.read(
            DriftSqlType.string,
            data['${effectivePrefix}transcript'],
          )!,
      language:
          attachedDatabase.typeMapping.read(
            DriftSqlType.string,
            data['${effectivePrefix}language'],
          )!,
      summary:
          attachedDatabase.typeMapping.read(
            DriftSqlType.string,
            data['${effectivePrefix}summary'],
          )!,
      emergency:
          attachedDatabase.typeMapping.read(
            DriftSqlType.bool,
            data['${effectivePrefix}emergency'],
          )!,
      sampleMode:
          attachedDatabase.typeMapping.read(
            DriftSqlType.bool,
            data['${effectivePrefix}sample_mode'],
          )!,
      extractionJson: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}extraction_json'],
      ),
    );
  }

  @override
  $ConversationsTable createAlias(String alias) {
    return $ConversationsTable(attachedDatabase, alias);
  }
}

class Conversation extends DataClass implements Insertable<Conversation> {
  final int id;
  final DateTime createdAt;
  final String state;
  final String originalTranscript;
  final String transcript;
  final String language;
  final String summary;
  final bool emergency;
  final bool sampleMode;

  /// Last extraction JSON, so a draft can be resumed after refresh or an error.
  final String? extractionJson;
  const Conversation({
    required this.id,
    required this.createdAt,
    required this.state,
    required this.originalTranscript,
    required this.transcript,
    required this.language,
    required this.summary,
    required this.emergency,
    required this.sampleMode,
    this.extractionJson,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['created_at'] = Variable<DateTime>(createdAt);
    map['state'] = Variable<String>(state);
    map['original_transcript'] = Variable<String>(originalTranscript);
    map['transcript'] = Variable<String>(transcript);
    map['language'] = Variable<String>(language);
    map['summary'] = Variable<String>(summary);
    map['emergency'] = Variable<bool>(emergency);
    map['sample_mode'] = Variable<bool>(sampleMode);
    if (!nullToAbsent || extractionJson != null) {
      map['extraction_json'] = Variable<String>(extractionJson);
    }
    return map;
  }

  ConversationsCompanion toCompanion(bool nullToAbsent) {
    return ConversationsCompanion(
      id: Value(id),
      createdAt: Value(createdAt),
      state: Value(state),
      originalTranscript: Value(originalTranscript),
      transcript: Value(transcript),
      language: Value(language),
      summary: Value(summary),
      emergency: Value(emergency),
      sampleMode: Value(sampleMode),
      extractionJson:
          extractionJson == null && nullToAbsent
              ? const Value.absent()
              : Value(extractionJson),
    );
  }

  factory Conversation.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return Conversation(
      id: serializer.fromJson<int>(json['id']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
      state: serializer.fromJson<String>(json['state']),
      originalTranscript: serializer.fromJson<String>(
        json['originalTranscript'],
      ),
      transcript: serializer.fromJson<String>(json['transcript']),
      language: serializer.fromJson<String>(json['language']),
      summary: serializer.fromJson<String>(json['summary']),
      emergency: serializer.fromJson<bool>(json['emergency']),
      sampleMode: serializer.fromJson<bool>(json['sampleMode']),
      extractionJson: serializer.fromJson<String?>(json['extractionJson']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'createdAt': serializer.toJson<DateTime>(createdAt),
      'state': serializer.toJson<String>(state),
      'originalTranscript': serializer.toJson<String>(originalTranscript),
      'transcript': serializer.toJson<String>(transcript),
      'language': serializer.toJson<String>(language),
      'summary': serializer.toJson<String>(summary),
      'emergency': serializer.toJson<bool>(emergency),
      'sampleMode': serializer.toJson<bool>(sampleMode),
      'extractionJson': serializer.toJson<String?>(extractionJson),
    };
  }

  Conversation copyWith({
    int? id,
    DateTime? createdAt,
    String? state,
    String? originalTranscript,
    String? transcript,
    String? language,
    String? summary,
    bool? emergency,
    bool? sampleMode,
    Value<String?> extractionJson = const Value.absent(),
  }) => Conversation(
    id: id ?? this.id,
    createdAt: createdAt ?? this.createdAt,
    state: state ?? this.state,
    originalTranscript: originalTranscript ?? this.originalTranscript,
    transcript: transcript ?? this.transcript,
    language: language ?? this.language,
    summary: summary ?? this.summary,
    emergency: emergency ?? this.emergency,
    sampleMode: sampleMode ?? this.sampleMode,
    extractionJson:
        extractionJson.present ? extractionJson.value : this.extractionJson,
  );
  Conversation copyWithCompanion(ConversationsCompanion data) {
    return Conversation(
      id: data.id.present ? data.id.value : this.id,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      state: data.state.present ? data.state.value : this.state,
      originalTranscript:
          data.originalTranscript.present
              ? data.originalTranscript.value
              : this.originalTranscript,
      transcript:
          data.transcript.present ? data.transcript.value : this.transcript,
      language: data.language.present ? data.language.value : this.language,
      summary: data.summary.present ? data.summary.value : this.summary,
      emergency: data.emergency.present ? data.emergency.value : this.emergency,
      sampleMode:
          data.sampleMode.present ? data.sampleMode.value : this.sampleMode,
      extractionJson:
          data.extractionJson.present
              ? data.extractionJson.value
              : this.extractionJson,
    );
  }

  @override
  String toString() {
    return (StringBuffer('Conversation(')
          ..write('id: $id, ')
          ..write('createdAt: $createdAt, ')
          ..write('state: $state, ')
          ..write('originalTranscript: $originalTranscript, ')
          ..write('transcript: $transcript, ')
          ..write('language: $language, ')
          ..write('summary: $summary, ')
          ..write('emergency: $emergency, ')
          ..write('sampleMode: $sampleMode, ')
          ..write('extractionJson: $extractionJson')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    createdAt,
    state,
    originalTranscript,
    transcript,
    language,
    summary,
    emergency,
    sampleMode,
    extractionJson,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is Conversation &&
          other.id == this.id &&
          other.createdAt == this.createdAt &&
          other.state == this.state &&
          other.originalTranscript == this.originalTranscript &&
          other.transcript == this.transcript &&
          other.language == this.language &&
          other.summary == this.summary &&
          other.emergency == this.emergency &&
          other.sampleMode == this.sampleMode &&
          other.extractionJson == this.extractionJson);
}

class ConversationsCompanion extends UpdateCompanion<Conversation> {
  final Value<int> id;
  final Value<DateTime> createdAt;
  final Value<String> state;
  final Value<String> originalTranscript;
  final Value<String> transcript;
  final Value<String> language;
  final Value<String> summary;
  final Value<bool> emergency;
  final Value<bool> sampleMode;
  final Value<String?> extractionJson;
  const ConversationsCompanion({
    this.id = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.state = const Value.absent(),
    this.originalTranscript = const Value.absent(),
    this.transcript = const Value.absent(),
    this.language = const Value.absent(),
    this.summary = const Value.absent(),
    this.emergency = const Value.absent(),
    this.sampleMode = const Value.absent(),
    this.extractionJson = const Value.absent(),
  });
  ConversationsCompanion.insert({
    this.id = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.state = const Value.absent(),
    required String originalTranscript,
    required String transcript,
    this.language = const Value.absent(),
    this.summary = const Value.absent(),
    this.emergency = const Value.absent(),
    this.sampleMode = const Value.absent(),
    this.extractionJson = const Value.absent(),
  }) : originalTranscript = Value(originalTranscript),
       transcript = Value(transcript);
  static Insertable<Conversation> custom({
    Expression<int>? id,
    Expression<DateTime>? createdAt,
    Expression<String>? state,
    Expression<String>? originalTranscript,
    Expression<String>? transcript,
    Expression<String>? language,
    Expression<String>? summary,
    Expression<bool>? emergency,
    Expression<bool>? sampleMode,
    Expression<String>? extractionJson,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (createdAt != null) 'created_at': createdAt,
      if (state != null) 'state': state,
      if (originalTranscript != null) 'original_transcript': originalTranscript,
      if (transcript != null) 'transcript': transcript,
      if (language != null) 'language': language,
      if (summary != null) 'summary': summary,
      if (emergency != null) 'emergency': emergency,
      if (sampleMode != null) 'sample_mode': sampleMode,
      if (extractionJson != null) 'extraction_json': extractionJson,
    });
  }

  ConversationsCompanion copyWith({
    Value<int>? id,
    Value<DateTime>? createdAt,
    Value<String>? state,
    Value<String>? originalTranscript,
    Value<String>? transcript,
    Value<String>? language,
    Value<String>? summary,
    Value<bool>? emergency,
    Value<bool>? sampleMode,
    Value<String?>? extractionJson,
  }) {
    return ConversationsCompanion(
      id: id ?? this.id,
      createdAt: createdAt ?? this.createdAt,
      state: state ?? this.state,
      originalTranscript: originalTranscript ?? this.originalTranscript,
      transcript: transcript ?? this.transcript,
      language: language ?? this.language,
      summary: summary ?? this.summary,
      emergency: emergency ?? this.emergency,
      sampleMode: sampleMode ?? this.sampleMode,
      extractionJson: extractionJson ?? this.extractionJson,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<DateTime>(createdAt.value);
    }
    if (state.present) {
      map['state'] = Variable<String>(state.value);
    }
    if (originalTranscript.present) {
      map['original_transcript'] = Variable<String>(originalTranscript.value);
    }
    if (transcript.present) {
      map['transcript'] = Variable<String>(transcript.value);
    }
    if (language.present) {
      map['language'] = Variable<String>(language.value);
    }
    if (summary.present) {
      map['summary'] = Variable<String>(summary.value);
    }
    if (emergency.present) {
      map['emergency'] = Variable<bool>(emergency.value);
    }
    if (sampleMode.present) {
      map['sample_mode'] = Variable<bool>(sampleMode.value);
    }
    if (extractionJson.present) {
      map['extraction_json'] = Variable<String>(extractionJson.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('ConversationsCompanion(')
          ..write('id: $id, ')
          ..write('createdAt: $createdAt, ')
          ..write('state: $state, ')
          ..write('originalTranscript: $originalTranscript, ')
          ..write('transcript: $transcript, ')
          ..write('language: $language, ')
          ..write('summary: $summary, ')
          ..write('emergency: $emergency, ')
          ..write('sampleMode: $sampleMode, ')
          ..write('extractionJson: $extractionJson')
          ..write(')'))
        .toString();
  }
}

class $SavedActionsTable extends SavedActions
    with TableInfo<$SavedActionsTable, SavedAction> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $SavedActionsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    hasAutoIncrement: true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'PRIMARY KEY AUTOINCREMENT',
    ),
  );
  static const VerificationMeta _conversationIdMeta = const VerificationMeta(
    'conversationId',
  );
  @override
  late final GeneratedColumn<int> conversationId = GeneratedColumn<int>(
    'conversation_id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES conversations (id) ON DELETE CASCADE',
    ),
  );
  static const VerificationMeta _itemKeyMeta = const VerificationMeta(
    'itemKey',
  );
  @override
  late final GeneratedColumn<String> itemKey = GeneratedColumn<String>(
    'item_key',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _categoryMeta = const VerificationMeta(
    'category',
  );
  @override
  late final GeneratedColumn<String> category = GeneratedColumn<String>(
    'category',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _statusMeta = const VerificationMeta('status');
  @override
  late final GeneratedColumn<String> status = GeneratedColumn<String>(
    'status',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _sourcePhraseMeta = const VerificationMeta(
    'sourcePhrase',
  );
  @override
  late final GeneratedColumn<String> sourcePhrase = GeneratedColumn<String>(
    'source_phrase',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _displayTextMeta = const VerificationMeta(
    'displayText',
  );
  @override
  late final GeneratedColumn<String> displayText = GeneratedColumn<String>(
    'display_text',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _spokenTextMeta = const VerificationMeta(
    'spokenText',
  );
  @override
  late final GeneratedColumn<String> spokenText = GeneratedColumn<String>(
    'spoken_text',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _actionDateMeta = const VerificationMeta(
    'actionDate',
  );
  @override
  late final GeneratedColumn<String> actionDate = GeneratedColumn<String>(
    'action_date',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _actionTimeMeta = const VerificationMeta(
    'actionTime',
  );
  @override
  late final GeneratedColumn<String> actionTime = GeneratedColumn<String>(
    'action_time',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _amountMeta = const VerificationMeta('amount');
  @override
  late final GeneratedColumn<String> amount = GeneratedColumn<String>(
    'amount',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _riskMeta = const VerificationMeta('risk');
  @override
  late final GeneratedColumn<String> risk = GeneratedColumn<String>(
    'risk',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _doneMeta = const VerificationMeta('done');
  @override
  late final GeneratedColumn<bool> done = GeneratedColumn<bool>(
    'done',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("done" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _checkedSourceMeta = const VerificationMeta(
    'checkedSource',
  );
  @override
  late final GeneratedColumn<String> checkedSource = GeneratedColumn<String>(
    'checked_source',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _checkedAtMeta = const VerificationMeta(
    'checkedAt',
  );
  @override
  late final GeneratedColumn<DateTime> checkedAt = GeneratedColumn<DateTime>(
    'checked_at',
    aliasedName,
    true,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _timeConfirmedMeta = const VerificationMeta(
    'timeConfirmed',
  );
  @override
  late final GeneratedColumn<bool> timeConfirmed = GeneratedColumn<bool>(
    'time_confirmed',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("time_confirmed" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _remindToAskMeta = const VerificationMeta(
    'remindToAsk',
  );
  @override
  late final GeneratedColumn<bool> remindToAsk = GeneratedColumn<bool>(
    'remind_to_ask',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("remind_to_ask" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    conversationId,
    itemKey,
    category,
    status,
    sourcePhrase,
    displayText,
    spokenText,
    actionDate,
    actionTime,
    amount,
    risk,
    done,
    checkedSource,
    checkedAt,
    timeConfirmed,
    remindToAsk,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'saved_actions';
  @override
  VerificationContext validateIntegrity(
    Insertable<SavedAction> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('conversation_id')) {
      context.handle(
        _conversationIdMeta,
        conversationId.isAcceptableOrUnknown(
          data['conversation_id']!,
          _conversationIdMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_conversationIdMeta);
    }
    if (data.containsKey('item_key')) {
      context.handle(
        _itemKeyMeta,
        itemKey.isAcceptableOrUnknown(data['item_key']!, _itemKeyMeta),
      );
    } else if (isInserting) {
      context.missing(_itemKeyMeta);
    }
    if (data.containsKey('category')) {
      context.handle(
        _categoryMeta,
        category.isAcceptableOrUnknown(data['category']!, _categoryMeta),
      );
    } else if (isInserting) {
      context.missing(_categoryMeta);
    }
    if (data.containsKey('status')) {
      context.handle(
        _statusMeta,
        status.isAcceptableOrUnknown(data['status']!, _statusMeta),
      );
    } else if (isInserting) {
      context.missing(_statusMeta);
    }
    if (data.containsKey('source_phrase')) {
      context.handle(
        _sourcePhraseMeta,
        sourcePhrase.isAcceptableOrUnknown(
          data['source_phrase']!,
          _sourcePhraseMeta,
        ),
      );
    }
    if (data.containsKey('display_text')) {
      context.handle(
        _displayTextMeta,
        displayText.isAcceptableOrUnknown(
          data['display_text']!,
          _displayTextMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_displayTextMeta);
    }
    if (data.containsKey('spoken_text')) {
      context.handle(
        _spokenTextMeta,
        spokenText.isAcceptableOrUnknown(data['spoken_text']!, _spokenTextMeta),
      );
    } else if (isInserting) {
      context.missing(_spokenTextMeta);
    }
    if (data.containsKey('action_date')) {
      context.handle(
        _actionDateMeta,
        actionDate.isAcceptableOrUnknown(data['action_date']!, _actionDateMeta),
      );
    }
    if (data.containsKey('action_time')) {
      context.handle(
        _actionTimeMeta,
        actionTime.isAcceptableOrUnknown(data['action_time']!, _actionTimeMeta),
      );
    }
    if (data.containsKey('amount')) {
      context.handle(
        _amountMeta,
        amount.isAcceptableOrUnknown(data['amount']!, _amountMeta),
      );
    }
    if (data.containsKey('risk')) {
      context.handle(
        _riskMeta,
        risk.isAcceptableOrUnknown(data['risk']!, _riskMeta),
      );
    }
    if (data.containsKey('done')) {
      context.handle(
        _doneMeta,
        done.isAcceptableOrUnknown(data['done']!, _doneMeta),
      );
    }
    if (data.containsKey('checked_source')) {
      context.handle(
        _checkedSourceMeta,
        checkedSource.isAcceptableOrUnknown(
          data['checked_source']!,
          _checkedSourceMeta,
        ),
      );
    }
    if (data.containsKey('checked_at')) {
      context.handle(
        _checkedAtMeta,
        checkedAt.isAcceptableOrUnknown(data['checked_at']!, _checkedAtMeta),
      );
    }
    if (data.containsKey('time_confirmed')) {
      context.handle(
        _timeConfirmedMeta,
        timeConfirmed.isAcceptableOrUnknown(
          data['time_confirmed']!,
          _timeConfirmedMeta,
        ),
      );
    }
    if (data.containsKey('remind_to_ask')) {
      context.handle(
        _remindToAskMeta,
        remindToAsk.isAcceptableOrUnknown(
          data['remind_to_ask']!,
          _remindToAskMeta,
        ),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  SavedAction map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return SavedAction(
      id:
          attachedDatabase.typeMapping.read(
            DriftSqlType.int,
            data['${effectivePrefix}id'],
          )!,
      conversationId:
          attachedDatabase.typeMapping.read(
            DriftSqlType.int,
            data['${effectivePrefix}conversation_id'],
          )!,
      itemKey:
          attachedDatabase.typeMapping.read(
            DriftSqlType.string,
            data['${effectivePrefix}item_key'],
          )!,
      category:
          attachedDatabase.typeMapping.read(
            DriftSqlType.string,
            data['${effectivePrefix}category'],
          )!,
      status:
          attachedDatabase.typeMapping.read(
            DriftSqlType.string,
            data['${effectivePrefix}status'],
          )!,
      sourcePhrase: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}source_phrase'],
      ),
      displayText:
          attachedDatabase.typeMapping.read(
            DriftSqlType.string,
            data['${effectivePrefix}display_text'],
          )!,
      spokenText:
          attachedDatabase.typeMapping.read(
            DriftSqlType.string,
            data['${effectivePrefix}spoken_text'],
          )!,
      actionDate: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}action_date'],
      ),
      actionTime: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}action_time'],
      ),
      amount: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}amount'],
      ),
      risk: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}risk'],
      ),
      done:
          attachedDatabase.typeMapping.read(
            DriftSqlType.bool,
            data['${effectivePrefix}done'],
          )!,
      checkedSource: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}checked_source'],
      ),
      checkedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}checked_at'],
      ),
      timeConfirmed:
          attachedDatabase.typeMapping.read(
            DriftSqlType.bool,
            data['${effectivePrefix}time_confirmed'],
          )!,
      remindToAsk:
          attachedDatabase.typeMapping.read(
            DriftSqlType.bool,
            data['${effectivePrefix}remind_to_ask'],
          )!,
    );
  }

  @override
  $SavedActionsTable createAlias(String alias) {
    return $SavedActionsTable(attachedDatabase, alias);
  }
}

class SavedAction extends DataClass implements Insertable<SavedAction> {
  final int id;
  final int conversationId;
  final String itemKey;
  final String category;
  final String status;
  final String? sourcePhrase;
  final String displayText;
  final String spokenText;
  final String? actionDate;
  final String? actionTime;
  final String? amount;
  final String? risk;
  final bool done;

  /// "Checked with source": who the user says confirmed it, and when they reported it.
  final String? checkedSource;
  final DateTime? checkedAt;

  /// Medicine reminders need a time the user explicitly confirmed.
  final bool timeConfirmed;
  final bool remindToAsk;
  const SavedAction({
    required this.id,
    required this.conversationId,
    required this.itemKey,
    required this.category,
    required this.status,
    this.sourcePhrase,
    required this.displayText,
    required this.spokenText,
    this.actionDate,
    this.actionTime,
    this.amount,
    this.risk,
    required this.done,
    this.checkedSource,
    this.checkedAt,
    required this.timeConfirmed,
    required this.remindToAsk,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['conversation_id'] = Variable<int>(conversationId);
    map['item_key'] = Variable<String>(itemKey);
    map['category'] = Variable<String>(category);
    map['status'] = Variable<String>(status);
    if (!nullToAbsent || sourcePhrase != null) {
      map['source_phrase'] = Variable<String>(sourcePhrase);
    }
    map['display_text'] = Variable<String>(displayText);
    map['spoken_text'] = Variable<String>(spokenText);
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
    map['done'] = Variable<bool>(done);
    if (!nullToAbsent || checkedSource != null) {
      map['checked_source'] = Variable<String>(checkedSource);
    }
    if (!nullToAbsent || checkedAt != null) {
      map['checked_at'] = Variable<DateTime>(checkedAt);
    }
    map['time_confirmed'] = Variable<bool>(timeConfirmed);
    map['remind_to_ask'] = Variable<bool>(remindToAsk);
    return map;
  }

  SavedActionsCompanion toCompanion(bool nullToAbsent) {
    return SavedActionsCompanion(
      id: Value(id),
      conversationId: Value(conversationId),
      itemKey: Value(itemKey),
      category: Value(category),
      status: Value(status),
      sourcePhrase:
          sourcePhrase == null && nullToAbsent
              ? const Value.absent()
              : Value(sourcePhrase),
      displayText: Value(displayText),
      spokenText: Value(spokenText),
      actionDate:
          actionDate == null && nullToAbsent
              ? const Value.absent()
              : Value(actionDate),
      actionTime:
          actionTime == null && nullToAbsent
              ? const Value.absent()
              : Value(actionTime),
      amount:
          amount == null && nullToAbsent ? const Value.absent() : Value(amount),
      risk: risk == null && nullToAbsent ? const Value.absent() : Value(risk),
      done: Value(done),
      checkedSource:
          checkedSource == null && nullToAbsent
              ? const Value.absent()
              : Value(checkedSource),
      checkedAt:
          checkedAt == null && nullToAbsent
              ? const Value.absent()
              : Value(checkedAt),
      timeConfirmed: Value(timeConfirmed),
      remindToAsk: Value(remindToAsk),
    );
  }

  factory SavedAction.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return SavedAction(
      id: serializer.fromJson<int>(json['id']),
      conversationId: serializer.fromJson<int>(json['conversationId']),
      itemKey: serializer.fromJson<String>(json['itemKey']),
      category: serializer.fromJson<String>(json['category']),
      status: serializer.fromJson<String>(json['status']),
      sourcePhrase: serializer.fromJson<String?>(json['sourcePhrase']),
      displayText: serializer.fromJson<String>(json['displayText']),
      spokenText: serializer.fromJson<String>(json['spokenText']),
      actionDate: serializer.fromJson<String?>(json['actionDate']),
      actionTime: serializer.fromJson<String?>(json['actionTime']),
      amount: serializer.fromJson<String?>(json['amount']),
      risk: serializer.fromJson<String?>(json['risk']),
      done: serializer.fromJson<bool>(json['done']),
      checkedSource: serializer.fromJson<String?>(json['checkedSource']),
      checkedAt: serializer.fromJson<DateTime?>(json['checkedAt']),
      timeConfirmed: serializer.fromJson<bool>(json['timeConfirmed']),
      remindToAsk: serializer.fromJson<bool>(json['remindToAsk']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'conversationId': serializer.toJson<int>(conversationId),
      'itemKey': serializer.toJson<String>(itemKey),
      'category': serializer.toJson<String>(category),
      'status': serializer.toJson<String>(status),
      'sourcePhrase': serializer.toJson<String?>(sourcePhrase),
      'displayText': serializer.toJson<String>(displayText),
      'spokenText': serializer.toJson<String>(spokenText),
      'actionDate': serializer.toJson<String?>(actionDate),
      'actionTime': serializer.toJson<String?>(actionTime),
      'amount': serializer.toJson<String?>(amount),
      'risk': serializer.toJson<String?>(risk),
      'done': serializer.toJson<bool>(done),
      'checkedSource': serializer.toJson<String?>(checkedSource),
      'checkedAt': serializer.toJson<DateTime?>(checkedAt),
      'timeConfirmed': serializer.toJson<bool>(timeConfirmed),
      'remindToAsk': serializer.toJson<bool>(remindToAsk),
    };
  }

  SavedAction copyWith({
    int? id,
    int? conversationId,
    String? itemKey,
    String? category,
    String? status,
    Value<String?> sourcePhrase = const Value.absent(),
    String? displayText,
    String? spokenText,
    Value<String?> actionDate = const Value.absent(),
    Value<String?> actionTime = const Value.absent(),
    Value<String?> amount = const Value.absent(),
    Value<String?> risk = const Value.absent(),
    bool? done,
    Value<String?> checkedSource = const Value.absent(),
    Value<DateTime?> checkedAt = const Value.absent(),
    bool? timeConfirmed,
    bool? remindToAsk,
  }) => SavedAction(
    id: id ?? this.id,
    conversationId: conversationId ?? this.conversationId,
    itemKey: itemKey ?? this.itemKey,
    category: category ?? this.category,
    status: status ?? this.status,
    sourcePhrase: sourcePhrase.present ? sourcePhrase.value : this.sourcePhrase,
    displayText: displayText ?? this.displayText,
    spokenText: spokenText ?? this.spokenText,
    actionDate: actionDate.present ? actionDate.value : this.actionDate,
    actionTime: actionTime.present ? actionTime.value : this.actionTime,
    amount: amount.present ? amount.value : this.amount,
    risk: risk.present ? risk.value : this.risk,
    done: done ?? this.done,
    checkedSource:
        checkedSource.present ? checkedSource.value : this.checkedSource,
    checkedAt: checkedAt.present ? checkedAt.value : this.checkedAt,
    timeConfirmed: timeConfirmed ?? this.timeConfirmed,
    remindToAsk: remindToAsk ?? this.remindToAsk,
  );
  SavedAction copyWithCompanion(SavedActionsCompanion data) {
    return SavedAction(
      id: data.id.present ? data.id.value : this.id,
      conversationId:
          data.conversationId.present
              ? data.conversationId.value
              : this.conversationId,
      itemKey: data.itemKey.present ? data.itemKey.value : this.itemKey,
      category: data.category.present ? data.category.value : this.category,
      status: data.status.present ? data.status.value : this.status,
      sourcePhrase:
          data.sourcePhrase.present
              ? data.sourcePhrase.value
              : this.sourcePhrase,
      displayText:
          data.displayText.present ? data.displayText.value : this.displayText,
      spokenText:
          data.spokenText.present ? data.spokenText.value : this.spokenText,
      actionDate:
          data.actionDate.present ? data.actionDate.value : this.actionDate,
      actionTime:
          data.actionTime.present ? data.actionTime.value : this.actionTime,
      amount: data.amount.present ? data.amount.value : this.amount,
      risk: data.risk.present ? data.risk.value : this.risk,
      done: data.done.present ? data.done.value : this.done,
      checkedSource:
          data.checkedSource.present
              ? data.checkedSource.value
              : this.checkedSource,
      checkedAt: data.checkedAt.present ? data.checkedAt.value : this.checkedAt,
      timeConfirmed:
          data.timeConfirmed.present
              ? data.timeConfirmed.value
              : this.timeConfirmed,
      remindToAsk:
          data.remindToAsk.present ? data.remindToAsk.value : this.remindToAsk,
    );
  }

  @override
  String toString() {
    return (StringBuffer('SavedAction(')
          ..write('id: $id, ')
          ..write('conversationId: $conversationId, ')
          ..write('itemKey: $itemKey, ')
          ..write('category: $category, ')
          ..write('status: $status, ')
          ..write('sourcePhrase: $sourcePhrase, ')
          ..write('displayText: $displayText, ')
          ..write('spokenText: $spokenText, ')
          ..write('actionDate: $actionDate, ')
          ..write('actionTime: $actionTime, ')
          ..write('amount: $amount, ')
          ..write('risk: $risk, ')
          ..write('done: $done, ')
          ..write('checkedSource: $checkedSource, ')
          ..write('checkedAt: $checkedAt, ')
          ..write('timeConfirmed: $timeConfirmed, ')
          ..write('remindToAsk: $remindToAsk')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    conversationId,
    itemKey,
    category,
    status,
    sourcePhrase,
    displayText,
    spokenText,
    actionDate,
    actionTime,
    amount,
    risk,
    done,
    checkedSource,
    checkedAt,
    timeConfirmed,
    remindToAsk,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is SavedAction &&
          other.id == this.id &&
          other.conversationId == this.conversationId &&
          other.itemKey == this.itemKey &&
          other.category == this.category &&
          other.status == this.status &&
          other.sourcePhrase == this.sourcePhrase &&
          other.displayText == this.displayText &&
          other.spokenText == this.spokenText &&
          other.actionDate == this.actionDate &&
          other.actionTime == this.actionTime &&
          other.amount == this.amount &&
          other.risk == this.risk &&
          other.done == this.done &&
          other.checkedSource == this.checkedSource &&
          other.checkedAt == this.checkedAt &&
          other.timeConfirmed == this.timeConfirmed &&
          other.remindToAsk == this.remindToAsk);
}

class SavedActionsCompanion extends UpdateCompanion<SavedAction> {
  final Value<int> id;
  final Value<int> conversationId;
  final Value<String> itemKey;
  final Value<String> category;
  final Value<String> status;
  final Value<String?> sourcePhrase;
  final Value<String> displayText;
  final Value<String> spokenText;
  final Value<String?> actionDate;
  final Value<String?> actionTime;
  final Value<String?> amount;
  final Value<String?> risk;
  final Value<bool> done;
  final Value<String?> checkedSource;
  final Value<DateTime?> checkedAt;
  final Value<bool> timeConfirmed;
  final Value<bool> remindToAsk;
  const SavedActionsCompanion({
    this.id = const Value.absent(),
    this.conversationId = const Value.absent(),
    this.itemKey = const Value.absent(),
    this.category = const Value.absent(),
    this.status = const Value.absent(),
    this.sourcePhrase = const Value.absent(),
    this.displayText = const Value.absent(),
    this.spokenText = const Value.absent(),
    this.actionDate = const Value.absent(),
    this.actionTime = const Value.absent(),
    this.amount = const Value.absent(),
    this.risk = const Value.absent(),
    this.done = const Value.absent(),
    this.checkedSource = const Value.absent(),
    this.checkedAt = const Value.absent(),
    this.timeConfirmed = const Value.absent(),
    this.remindToAsk = const Value.absent(),
  });
  SavedActionsCompanion.insert({
    this.id = const Value.absent(),
    required int conversationId,
    required String itemKey,
    required String category,
    required String status,
    this.sourcePhrase = const Value.absent(),
    required String displayText,
    required String spokenText,
    this.actionDate = const Value.absent(),
    this.actionTime = const Value.absent(),
    this.amount = const Value.absent(),
    this.risk = const Value.absent(),
    this.done = const Value.absent(),
    this.checkedSource = const Value.absent(),
    this.checkedAt = const Value.absent(),
    this.timeConfirmed = const Value.absent(),
    this.remindToAsk = const Value.absent(),
  }) : conversationId = Value(conversationId),
       itemKey = Value(itemKey),
       category = Value(category),
       status = Value(status),
       displayText = Value(displayText),
       spokenText = Value(spokenText);
  static Insertable<SavedAction> custom({
    Expression<int>? id,
    Expression<int>? conversationId,
    Expression<String>? itemKey,
    Expression<String>? category,
    Expression<String>? status,
    Expression<String>? sourcePhrase,
    Expression<String>? displayText,
    Expression<String>? spokenText,
    Expression<String>? actionDate,
    Expression<String>? actionTime,
    Expression<String>? amount,
    Expression<String>? risk,
    Expression<bool>? done,
    Expression<String>? checkedSource,
    Expression<DateTime>? checkedAt,
    Expression<bool>? timeConfirmed,
    Expression<bool>? remindToAsk,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (conversationId != null) 'conversation_id': conversationId,
      if (itemKey != null) 'item_key': itemKey,
      if (category != null) 'category': category,
      if (status != null) 'status': status,
      if (sourcePhrase != null) 'source_phrase': sourcePhrase,
      if (displayText != null) 'display_text': displayText,
      if (spokenText != null) 'spoken_text': spokenText,
      if (actionDate != null) 'action_date': actionDate,
      if (actionTime != null) 'action_time': actionTime,
      if (amount != null) 'amount': amount,
      if (risk != null) 'risk': risk,
      if (done != null) 'done': done,
      if (checkedSource != null) 'checked_source': checkedSource,
      if (checkedAt != null) 'checked_at': checkedAt,
      if (timeConfirmed != null) 'time_confirmed': timeConfirmed,
      if (remindToAsk != null) 'remind_to_ask': remindToAsk,
    });
  }

  SavedActionsCompanion copyWith({
    Value<int>? id,
    Value<int>? conversationId,
    Value<String>? itemKey,
    Value<String>? category,
    Value<String>? status,
    Value<String?>? sourcePhrase,
    Value<String>? displayText,
    Value<String>? spokenText,
    Value<String?>? actionDate,
    Value<String?>? actionTime,
    Value<String?>? amount,
    Value<String?>? risk,
    Value<bool>? done,
    Value<String?>? checkedSource,
    Value<DateTime?>? checkedAt,
    Value<bool>? timeConfirmed,
    Value<bool>? remindToAsk,
  }) {
    return SavedActionsCompanion(
      id: id ?? this.id,
      conversationId: conversationId ?? this.conversationId,
      itemKey: itemKey ?? this.itemKey,
      category: category ?? this.category,
      status: status ?? this.status,
      sourcePhrase: sourcePhrase ?? this.sourcePhrase,
      displayText: displayText ?? this.displayText,
      spokenText: spokenText ?? this.spokenText,
      actionDate: actionDate ?? this.actionDate,
      actionTime: actionTime ?? this.actionTime,
      amount: amount ?? this.amount,
      risk: risk ?? this.risk,
      done: done ?? this.done,
      checkedSource: checkedSource ?? this.checkedSource,
      checkedAt: checkedAt ?? this.checkedAt,
      timeConfirmed: timeConfirmed ?? this.timeConfirmed,
      remindToAsk: remindToAsk ?? this.remindToAsk,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (conversationId.present) {
      map['conversation_id'] = Variable<int>(conversationId.value);
    }
    if (itemKey.present) {
      map['item_key'] = Variable<String>(itemKey.value);
    }
    if (category.present) {
      map['category'] = Variable<String>(category.value);
    }
    if (status.present) {
      map['status'] = Variable<String>(status.value);
    }
    if (sourcePhrase.present) {
      map['source_phrase'] = Variable<String>(sourcePhrase.value);
    }
    if (displayText.present) {
      map['display_text'] = Variable<String>(displayText.value);
    }
    if (spokenText.present) {
      map['spoken_text'] = Variable<String>(spokenText.value);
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
    if (done.present) {
      map['done'] = Variable<bool>(done.value);
    }
    if (checkedSource.present) {
      map['checked_source'] = Variable<String>(checkedSource.value);
    }
    if (checkedAt.present) {
      map['checked_at'] = Variable<DateTime>(checkedAt.value);
    }
    if (timeConfirmed.present) {
      map['time_confirmed'] = Variable<bool>(timeConfirmed.value);
    }
    if (remindToAsk.present) {
      map['remind_to_ask'] = Variable<bool>(remindToAsk.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('SavedActionsCompanion(')
          ..write('id: $id, ')
          ..write('conversationId: $conversationId, ')
          ..write('itemKey: $itemKey, ')
          ..write('category: $category, ')
          ..write('status: $status, ')
          ..write('sourcePhrase: $sourcePhrase, ')
          ..write('displayText: $displayText, ')
          ..write('spokenText: $spokenText, ')
          ..write('actionDate: $actionDate, ')
          ..write('actionTime: $actionTime, ')
          ..write('amount: $amount, ')
          ..write('risk: $risk, ')
          ..write('done: $done, ')
          ..write('checkedSource: $checkedSource, ')
          ..write('checkedAt: $checkedAt, ')
          ..write('timeConfirmed: $timeConfirmed, ')
          ..write('remindToAsk: $remindToAsk')
          ..write(')'))
        .toString();
  }
}

class $RemindersTable extends Reminders
    with TableInfo<$RemindersTable, Reminder> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $RemindersTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    hasAutoIncrement: true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'PRIMARY KEY AUTOINCREMENT',
    ),
  );
  static const VerificationMeta _actionIdMeta = const VerificationMeta(
    'actionId',
  );
  @override
  late final GeneratedColumn<int> actionId = GeneratedColumn<int>(
    'action_id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES saved_actions (id) ON DELETE CASCADE',
    ),
  );
  static const VerificationMeta _remindAtMeta = const VerificationMeta(
    'remindAt',
  );
  @override
  late final GeneratedColumn<DateTime> remindAt = GeneratedColumn<DateTime>(
    'remind_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _kindMeta = const VerificationMeta('kind');
  @override
  late final GeneratedColumn<String> kind = GeneratedColumn<String>(
    'kind',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('action'),
  );
  static const VerificationMeta _firedMeta = const VerificationMeta('fired');
  @override
  late final GeneratedColumn<bool> fired = GeneratedColumn<bool>(
    'fired',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("fired" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  @override
  List<GeneratedColumn> get $columns => [id, actionId, remindAt, kind, fired];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'reminders';
  @override
  VerificationContext validateIntegrity(
    Insertable<Reminder> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('action_id')) {
      context.handle(
        _actionIdMeta,
        actionId.isAcceptableOrUnknown(data['action_id']!, _actionIdMeta),
      );
    } else if (isInserting) {
      context.missing(_actionIdMeta);
    }
    if (data.containsKey('remind_at')) {
      context.handle(
        _remindAtMeta,
        remindAt.isAcceptableOrUnknown(data['remind_at']!, _remindAtMeta),
      );
    } else if (isInserting) {
      context.missing(_remindAtMeta);
    }
    if (data.containsKey('kind')) {
      context.handle(
        _kindMeta,
        kind.isAcceptableOrUnknown(data['kind']!, _kindMeta),
      );
    }
    if (data.containsKey('fired')) {
      context.handle(
        _firedMeta,
        fired.isAcceptableOrUnknown(data['fired']!, _firedMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  Reminder map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return Reminder(
      id:
          attachedDatabase.typeMapping.read(
            DriftSqlType.int,
            data['${effectivePrefix}id'],
          )!,
      actionId:
          attachedDatabase.typeMapping.read(
            DriftSqlType.int,
            data['${effectivePrefix}action_id'],
          )!,
      remindAt:
          attachedDatabase.typeMapping.read(
            DriftSqlType.dateTime,
            data['${effectivePrefix}remind_at'],
          )!,
      kind:
          attachedDatabase.typeMapping.read(
            DriftSqlType.string,
            data['${effectivePrefix}kind'],
          )!,
      fired:
          attachedDatabase.typeMapping.read(
            DriftSqlType.bool,
            data['${effectivePrefix}fired'],
          )!,
    );
  }

  @override
  $RemindersTable createAlias(String alias) {
    return $RemindersTable(attachedDatabase, alias);
  }
}

class Reminder extends DataClass implements Insertable<Reminder> {
  final int id;
  final int actionId;
  final DateTime remindAt;

  /// `action` (do it) or `ask` (remind me to ask about an unresolved item).
  final String kind;
  final bool fired;
  const Reminder({
    required this.id,
    required this.actionId,
    required this.remindAt,
    required this.kind,
    required this.fired,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['action_id'] = Variable<int>(actionId);
    map['remind_at'] = Variable<DateTime>(remindAt);
    map['kind'] = Variable<String>(kind);
    map['fired'] = Variable<bool>(fired);
    return map;
  }

  RemindersCompanion toCompanion(bool nullToAbsent) {
    return RemindersCompanion(
      id: Value(id),
      actionId: Value(actionId),
      remindAt: Value(remindAt),
      kind: Value(kind),
      fired: Value(fired),
    );
  }

  factory Reminder.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return Reminder(
      id: serializer.fromJson<int>(json['id']),
      actionId: serializer.fromJson<int>(json['actionId']),
      remindAt: serializer.fromJson<DateTime>(json['remindAt']),
      kind: serializer.fromJson<String>(json['kind']),
      fired: serializer.fromJson<bool>(json['fired']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'actionId': serializer.toJson<int>(actionId),
      'remindAt': serializer.toJson<DateTime>(remindAt),
      'kind': serializer.toJson<String>(kind),
      'fired': serializer.toJson<bool>(fired),
    };
  }

  Reminder copyWith({
    int? id,
    int? actionId,
    DateTime? remindAt,
    String? kind,
    bool? fired,
  }) => Reminder(
    id: id ?? this.id,
    actionId: actionId ?? this.actionId,
    remindAt: remindAt ?? this.remindAt,
    kind: kind ?? this.kind,
    fired: fired ?? this.fired,
  );
  Reminder copyWithCompanion(RemindersCompanion data) {
    return Reminder(
      id: data.id.present ? data.id.value : this.id,
      actionId: data.actionId.present ? data.actionId.value : this.actionId,
      remindAt: data.remindAt.present ? data.remindAt.value : this.remindAt,
      kind: data.kind.present ? data.kind.value : this.kind,
      fired: data.fired.present ? data.fired.value : this.fired,
    );
  }

  @override
  String toString() {
    return (StringBuffer('Reminder(')
          ..write('id: $id, ')
          ..write('actionId: $actionId, ')
          ..write('remindAt: $remindAt, ')
          ..write('kind: $kind, ')
          ..write('fired: $fired')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, actionId, remindAt, kind, fired);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is Reminder &&
          other.id == this.id &&
          other.actionId == this.actionId &&
          other.remindAt == this.remindAt &&
          other.kind == this.kind &&
          other.fired == this.fired);
}

class RemindersCompanion extends UpdateCompanion<Reminder> {
  final Value<int> id;
  final Value<int> actionId;
  final Value<DateTime> remindAt;
  final Value<String> kind;
  final Value<bool> fired;
  const RemindersCompanion({
    this.id = const Value.absent(),
    this.actionId = const Value.absent(),
    this.remindAt = const Value.absent(),
    this.kind = const Value.absent(),
    this.fired = const Value.absent(),
  });
  RemindersCompanion.insert({
    this.id = const Value.absent(),
    required int actionId,
    required DateTime remindAt,
    this.kind = const Value.absent(),
    this.fired = const Value.absent(),
  }) : actionId = Value(actionId),
       remindAt = Value(remindAt);
  static Insertable<Reminder> custom({
    Expression<int>? id,
    Expression<int>? actionId,
    Expression<DateTime>? remindAt,
    Expression<String>? kind,
    Expression<bool>? fired,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (actionId != null) 'action_id': actionId,
      if (remindAt != null) 'remind_at': remindAt,
      if (kind != null) 'kind': kind,
      if (fired != null) 'fired': fired,
    });
  }

  RemindersCompanion copyWith({
    Value<int>? id,
    Value<int>? actionId,
    Value<DateTime>? remindAt,
    Value<String>? kind,
    Value<bool>? fired,
  }) {
    return RemindersCompanion(
      id: id ?? this.id,
      actionId: actionId ?? this.actionId,
      remindAt: remindAt ?? this.remindAt,
      kind: kind ?? this.kind,
      fired: fired ?? this.fired,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (actionId.present) {
      map['action_id'] = Variable<int>(actionId.value);
    }
    if (remindAt.present) {
      map['remind_at'] = Variable<DateTime>(remindAt.value);
    }
    if (kind.present) {
      map['kind'] = Variable<String>(kind.value);
    }
    if (fired.present) {
      map['fired'] = Variable<bool>(fired.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('RemindersCompanion(')
          ..write('id: $id, ')
          ..write('actionId: $actionId, ')
          ..write('remindAt: $remindAt, ')
          ..write('kind: $kind, ')
          ..write('fired: $fired')
          ..write(')'))
        .toString();
  }
}

class $AppSettingsTable extends AppSettings
    with TableInfo<$AppSettingsTable, AppSetting> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $AppSettingsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _keyMeta = const VerificationMeta('key');
  @override
  late final GeneratedColumn<String> key = GeneratedColumn<String>(
    'key',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _valueMeta = const VerificationMeta('value');
  @override
  late final GeneratedColumn<String> value = GeneratedColumn<String>(
    'value',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [key, value];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'app_settings';
  @override
  VerificationContext validateIntegrity(
    Insertable<AppSetting> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('key')) {
      context.handle(
        _keyMeta,
        key.isAcceptableOrUnknown(data['key']!, _keyMeta),
      );
    } else if (isInserting) {
      context.missing(_keyMeta);
    }
    if (data.containsKey('value')) {
      context.handle(
        _valueMeta,
        value.isAcceptableOrUnknown(data['value']!, _valueMeta),
      );
    } else if (isInserting) {
      context.missing(_valueMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {key};
  @override
  AppSetting map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return AppSetting(
      key:
          attachedDatabase.typeMapping.read(
            DriftSqlType.string,
            data['${effectivePrefix}key'],
          )!,
      value:
          attachedDatabase.typeMapping.read(
            DriftSqlType.string,
            data['${effectivePrefix}value'],
          )!,
    );
  }

  @override
  $AppSettingsTable createAlias(String alias) {
    return $AppSettingsTable(attachedDatabase, alias);
  }
}

class AppSetting extends DataClass implements Insertable<AppSetting> {
  final String key;
  final String value;
  const AppSetting({required this.key, required this.value});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['key'] = Variable<String>(key);
    map['value'] = Variable<String>(value);
    return map;
  }

  AppSettingsCompanion toCompanion(bool nullToAbsent) {
    return AppSettingsCompanion(key: Value(key), value: Value(value));
  }

  factory AppSetting.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return AppSetting(
      key: serializer.fromJson<String>(json['key']),
      value: serializer.fromJson<String>(json['value']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'key': serializer.toJson<String>(key),
      'value': serializer.toJson<String>(value),
    };
  }

  AppSetting copyWith({String? key, String? value}) =>
      AppSetting(key: key ?? this.key, value: value ?? this.value);
  AppSetting copyWithCompanion(AppSettingsCompanion data) {
    return AppSetting(
      key: data.key.present ? data.key.value : this.key,
      value: data.value.present ? data.value.value : this.value,
    );
  }

  @override
  String toString() {
    return (StringBuffer('AppSetting(')
          ..write('key: $key, ')
          ..write('value: $value')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(key, value);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is AppSetting &&
          other.key == this.key &&
          other.value == this.value);
}

class AppSettingsCompanion extends UpdateCompanion<AppSetting> {
  final Value<String> key;
  final Value<String> value;
  final Value<int> rowid;
  const AppSettingsCompanion({
    this.key = const Value.absent(),
    this.value = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  AppSettingsCompanion.insert({
    required String key,
    required String value,
    this.rowid = const Value.absent(),
  }) : key = Value(key),
       value = Value(value);
  static Insertable<AppSetting> custom({
    Expression<String>? key,
    Expression<String>? value,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (key != null) 'key': key,
      if (value != null) 'value': value,
      if (rowid != null) 'rowid': rowid,
    });
  }

  AppSettingsCompanion copyWith({
    Value<String>? key,
    Value<String>? value,
    Value<int>? rowid,
  }) {
    return AppSettingsCompanion(
      key: key ?? this.key,
      value: value ?? this.value,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (key.present) {
      map['key'] = Variable<String>(key.value);
    }
    if (value.present) {
      map['value'] = Variable<String>(value.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('AppSettingsCompanion(')
          ..write('key: $key, ')
          ..write('value: $value, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

abstract class _$AppDatabase extends GeneratedDatabase {
  _$AppDatabase(QueryExecutor e) : super(e);
  $AppDatabaseManager get managers => $AppDatabaseManager(this);
  late final $ConversationsTable conversations = $ConversationsTable(this);
  late final $SavedActionsTable savedActions = $SavedActionsTable(this);
  late final $RemindersTable reminders = $RemindersTable(this);
  late final $AppSettingsTable appSettings = $AppSettingsTable(this);
  @override
  Iterable<TableInfo<Table, Object?>> get allTables =>
      allSchemaEntities.whereType<TableInfo<Table, Object?>>();
  @override
  List<DatabaseSchemaEntity> get allSchemaEntities => [
    conversations,
    savedActions,
    reminders,
    appSettings,
  ];
  @override
  StreamQueryUpdateRules get streamUpdateRules => const StreamQueryUpdateRules([
    WritePropagation(
      on: TableUpdateQuery.onTableName(
        'conversations',
        limitUpdateKind: UpdateKind.delete,
      ),
      result: [TableUpdate('saved_actions', kind: UpdateKind.delete)],
    ),
    WritePropagation(
      on: TableUpdateQuery.onTableName(
        'saved_actions',
        limitUpdateKind: UpdateKind.delete,
      ),
      result: [TableUpdate('reminders', kind: UpdateKind.delete)],
    ),
  ]);
}

typedef $$ConversationsTableCreateCompanionBuilder =
    ConversationsCompanion Function({
      Value<int> id,
      Value<DateTime> createdAt,
      Value<String> state,
      required String originalTranscript,
      required String transcript,
      Value<String> language,
      Value<String> summary,
      Value<bool> emergency,
      Value<bool> sampleMode,
      Value<String?> extractionJson,
    });
typedef $$ConversationsTableUpdateCompanionBuilder =
    ConversationsCompanion Function({
      Value<int> id,
      Value<DateTime> createdAt,
      Value<String> state,
      Value<String> originalTranscript,
      Value<String> transcript,
      Value<String> language,
      Value<String> summary,
      Value<bool> emergency,
      Value<bool> sampleMode,
      Value<String?> extractionJson,
    });

final class $$ConversationsTableReferences
    extends BaseReferences<_$AppDatabase, $ConversationsTable, Conversation> {
  $$ConversationsTableReferences(
    super.$_db,
    super.$_table,
    super.$_typedResult,
  );

  static MultiTypedResultKey<$SavedActionsTable, List<SavedAction>>
  _savedActionsRefsTable(_$AppDatabase db) => MultiTypedResultKey.fromTable(
    db.savedActions,
    aliasName: $_aliasNameGenerator(
      db.conversations.id,
      db.savedActions.conversationId,
    ),
  );

  $$SavedActionsTableProcessedTableManager get savedActionsRefs {
    final manager = $$SavedActionsTableTableManager(
      $_db,
      $_db.savedActions,
    ).filter((f) => f.conversationId.id.sqlEquals($_itemColumn<int>('id')!));

    final cache = $_typedResult.readTableOrNull(_savedActionsRefsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }
}

class $$ConversationsTableFilterComposer
    extends Composer<_$AppDatabase, $ConversationsTable> {
  $$ConversationsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get state => $composableBuilder(
    column: $table.state,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get originalTranscript => $composableBuilder(
    column: $table.originalTranscript,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get transcript => $composableBuilder(
    column: $table.transcript,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get language => $composableBuilder(
    column: $table.language,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get summary => $composableBuilder(
    column: $table.summary,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get emergency => $composableBuilder(
    column: $table.emergency,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get sampleMode => $composableBuilder(
    column: $table.sampleMode,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get extractionJson => $composableBuilder(
    column: $table.extractionJson,
    builder: (column) => ColumnFilters(column),
  );

  Expression<bool> savedActionsRefs(
    Expression<bool> Function($$SavedActionsTableFilterComposer f) f,
  ) {
    final $$SavedActionsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.savedActions,
      getReferencedColumn: (t) => t.conversationId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$SavedActionsTableFilterComposer(
            $db: $db,
            $table: $db.savedActions,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$ConversationsTableOrderingComposer
    extends Composer<_$AppDatabase, $ConversationsTable> {
  $$ConversationsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get state => $composableBuilder(
    column: $table.state,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get originalTranscript => $composableBuilder(
    column: $table.originalTranscript,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get transcript => $composableBuilder(
    column: $table.transcript,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get language => $composableBuilder(
    column: $table.language,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get summary => $composableBuilder(
    column: $table.summary,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get emergency => $composableBuilder(
    column: $table.emergency,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get sampleMode => $composableBuilder(
    column: $table.sampleMode,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get extractionJson => $composableBuilder(
    column: $table.extractionJson,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$ConversationsTableAnnotationComposer
    extends Composer<_$AppDatabase, $ConversationsTable> {
  $$ConversationsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  GeneratedColumn<String> get state =>
      $composableBuilder(column: $table.state, builder: (column) => column);

  GeneratedColumn<String> get originalTranscript => $composableBuilder(
    column: $table.originalTranscript,
    builder: (column) => column,
  );

  GeneratedColumn<String> get transcript => $composableBuilder(
    column: $table.transcript,
    builder: (column) => column,
  );

  GeneratedColumn<String> get language =>
      $composableBuilder(column: $table.language, builder: (column) => column);

  GeneratedColumn<String> get summary =>
      $composableBuilder(column: $table.summary, builder: (column) => column);

  GeneratedColumn<bool> get emergency =>
      $composableBuilder(column: $table.emergency, builder: (column) => column);

  GeneratedColumn<bool> get sampleMode => $composableBuilder(
    column: $table.sampleMode,
    builder: (column) => column,
  );

  GeneratedColumn<String> get extractionJson => $composableBuilder(
    column: $table.extractionJson,
    builder: (column) => column,
  );

  Expression<T> savedActionsRefs<T extends Object>(
    Expression<T> Function($$SavedActionsTableAnnotationComposer a) f,
  ) {
    final $$SavedActionsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.savedActions,
      getReferencedColumn: (t) => t.conversationId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$SavedActionsTableAnnotationComposer(
            $db: $db,
            $table: $db.savedActions,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$ConversationsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $ConversationsTable,
          Conversation,
          $$ConversationsTableFilterComposer,
          $$ConversationsTableOrderingComposer,
          $$ConversationsTableAnnotationComposer,
          $$ConversationsTableCreateCompanionBuilder,
          $$ConversationsTableUpdateCompanionBuilder,
          (Conversation, $$ConversationsTableReferences),
          Conversation,
          PrefetchHooks Function({bool savedActionsRefs})
        > {
  $$ConversationsTableTableManager(_$AppDatabase db, $ConversationsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer:
              () => $$ConversationsTableFilterComposer($db: db, $table: table),
          createOrderingComposer:
              () =>
                  $$ConversationsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer:
              () => $$ConversationsTableAnnotationComposer(
                $db: db,
                $table: table,
              ),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
                Value<String> state = const Value.absent(),
                Value<String> originalTranscript = const Value.absent(),
                Value<String> transcript = const Value.absent(),
                Value<String> language = const Value.absent(),
                Value<String> summary = const Value.absent(),
                Value<bool> emergency = const Value.absent(),
                Value<bool> sampleMode = const Value.absent(),
                Value<String?> extractionJson = const Value.absent(),
              }) => ConversationsCompanion(
                id: id,
                createdAt: createdAt,
                state: state,
                originalTranscript: originalTranscript,
                transcript: transcript,
                language: language,
                summary: summary,
                emergency: emergency,
                sampleMode: sampleMode,
                extractionJson: extractionJson,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
                Value<String> state = const Value.absent(),
                required String originalTranscript,
                required String transcript,
                Value<String> language = const Value.absent(),
                Value<String> summary = const Value.absent(),
                Value<bool> emergency = const Value.absent(),
                Value<bool> sampleMode = const Value.absent(),
                Value<String?> extractionJson = const Value.absent(),
              }) => ConversationsCompanion.insert(
                id: id,
                createdAt: createdAt,
                state: state,
                originalTranscript: originalTranscript,
                transcript: transcript,
                language: language,
                summary: summary,
                emergency: emergency,
                sampleMode: sampleMode,
                extractionJson: extractionJson,
              ),
          withReferenceMapper:
              (p0) =>
                  p0
                      .map(
                        (e) => (
                          e.readTable(table),
                          $$ConversationsTableReferences(db, table, e),
                        ),
                      )
                      .toList(),
          prefetchHooksCallback: ({savedActionsRefs = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [if (savedActionsRefs) db.savedActions],
              addJoins: null,
              getPrefetchedDataCallback: (items) async {
                return [
                  if (savedActionsRefs)
                    await $_getPrefetchedData<
                      Conversation,
                      $ConversationsTable,
                      SavedAction
                    >(
                      currentTable: table,
                      referencedTable: $$ConversationsTableReferences
                          ._savedActionsRefsTable(db),
                      managerFromTypedResult:
                          (p0) =>
                              $$ConversationsTableReferences(
                                db,
                                table,
                                p0,
                              ).savedActionsRefs,
                      referencedItemsForCurrentItem:
                          (item, referencedItems) => referencedItems.where(
                            (e) => e.conversationId == item.id,
                          ),
                      typedResults: items,
                    ),
                ];
              },
            );
          },
        ),
      );
}

typedef $$ConversationsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $ConversationsTable,
      Conversation,
      $$ConversationsTableFilterComposer,
      $$ConversationsTableOrderingComposer,
      $$ConversationsTableAnnotationComposer,
      $$ConversationsTableCreateCompanionBuilder,
      $$ConversationsTableUpdateCompanionBuilder,
      (Conversation, $$ConversationsTableReferences),
      Conversation,
      PrefetchHooks Function({bool savedActionsRefs})
    >;
typedef $$SavedActionsTableCreateCompanionBuilder =
    SavedActionsCompanion Function({
      Value<int> id,
      required int conversationId,
      required String itemKey,
      required String category,
      required String status,
      Value<String?> sourcePhrase,
      required String displayText,
      required String spokenText,
      Value<String?> actionDate,
      Value<String?> actionTime,
      Value<String?> amount,
      Value<String?> risk,
      Value<bool> done,
      Value<String?> checkedSource,
      Value<DateTime?> checkedAt,
      Value<bool> timeConfirmed,
      Value<bool> remindToAsk,
    });
typedef $$SavedActionsTableUpdateCompanionBuilder =
    SavedActionsCompanion Function({
      Value<int> id,
      Value<int> conversationId,
      Value<String> itemKey,
      Value<String> category,
      Value<String> status,
      Value<String?> sourcePhrase,
      Value<String> displayText,
      Value<String> spokenText,
      Value<String?> actionDate,
      Value<String?> actionTime,
      Value<String?> amount,
      Value<String?> risk,
      Value<bool> done,
      Value<String?> checkedSource,
      Value<DateTime?> checkedAt,
      Value<bool> timeConfirmed,
      Value<bool> remindToAsk,
    });

final class $$SavedActionsTableReferences
    extends BaseReferences<_$AppDatabase, $SavedActionsTable, SavedAction> {
  $$SavedActionsTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static $ConversationsTable _conversationIdTable(_$AppDatabase db) =>
      db.conversations.createAlias(
        $_aliasNameGenerator(
          db.savedActions.conversationId,
          db.conversations.id,
        ),
      );

  $$ConversationsTableProcessedTableManager get conversationId {
    final $_column = $_itemColumn<int>('conversation_id')!;

    final manager = $$ConversationsTableTableManager(
      $_db,
      $_db.conversations,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_conversationIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }

  static MultiTypedResultKey<$RemindersTable, List<Reminder>>
  _remindersRefsTable(_$AppDatabase db) => MultiTypedResultKey.fromTable(
    db.reminders,
    aliasName: $_aliasNameGenerator(db.savedActions.id, db.reminders.actionId),
  );

  $$RemindersTableProcessedTableManager get remindersRefs {
    final manager = $$RemindersTableTableManager(
      $_db,
      $_db.reminders,
    ).filter((f) => f.actionId.id.sqlEquals($_itemColumn<int>('id')!));

    final cache = $_typedResult.readTableOrNull(_remindersRefsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }
}

class $$SavedActionsTableFilterComposer
    extends Composer<_$AppDatabase, $SavedActionsTable> {
  $$SavedActionsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get itemKey => $composableBuilder(
    column: $table.itemKey,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get category => $composableBuilder(
    column: $table.category,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get status => $composableBuilder(
    column: $table.status,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get sourcePhrase => $composableBuilder(
    column: $table.sourcePhrase,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get displayText => $composableBuilder(
    column: $table.displayText,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get spokenText => $composableBuilder(
    column: $table.spokenText,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get actionDate => $composableBuilder(
    column: $table.actionDate,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get actionTime => $composableBuilder(
    column: $table.actionTime,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get amount => $composableBuilder(
    column: $table.amount,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get risk => $composableBuilder(
    column: $table.risk,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get done => $composableBuilder(
    column: $table.done,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get checkedSource => $composableBuilder(
    column: $table.checkedSource,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get checkedAt => $composableBuilder(
    column: $table.checkedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get timeConfirmed => $composableBuilder(
    column: $table.timeConfirmed,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get remindToAsk => $composableBuilder(
    column: $table.remindToAsk,
    builder: (column) => ColumnFilters(column),
  );

  $$ConversationsTableFilterComposer get conversationId {
    final $$ConversationsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.conversationId,
      referencedTable: $db.conversations,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ConversationsTableFilterComposer(
            $db: $db,
            $table: $db.conversations,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  Expression<bool> remindersRefs(
    Expression<bool> Function($$RemindersTableFilterComposer f) f,
  ) {
    final $$RemindersTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.reminders,
      getReferencedColumn: (t) => t.actionId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$RemindersTableFilterComposer(
            $db: $db,
            $table: $db.reminders,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$SavedActionsTableOrderingComposer
    extends Composer<_$AppDatabase, $SavedActionsTable> {
  $$SavedActionsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get itemKey => $composableBuilder(
    column: $table.itemKey,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get category => $composableBuilder(
    column: $table.category,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get status => $composableBuilder(
    column: $table.status,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get sourcePhrase => $composableBuilder(
    column: $table.sourcePhrase,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get displayText => $composableBuilder(
    column: $table.displayText,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get spokenText => $composableBuilder(
    column: $table.spokenText,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get actionDate => $composableBuilder(
    column: $table.actionDate,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get actionTime => $composableBuilder(
    column: $table.actionTime,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get amount => $composableBuilder(
    column: $table.amount,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get risk => $composableBuilder(
    column: $table.risk,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get done => $composableBuilder(
    column: $table.done,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get checkedSource => $composableBuilder(
    column: $table.checkedSource,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get checkedAt => $composableBuilder(
    column: $table.checkedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get timeConfirmed => $composableBuilder(
    column: $table.timeConfirmed,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get remindToAsk => $composableBuilder(
    column: $table.remindToAsk,
    builder: (column) => ColumnOrderings(column),
  );

  $$ConversationsTableOrderingComposer get conversationId {
    final $$ConversationsTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.conversationId,
      referencedTable: $db.conversations,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ConversationsTableOrderingComposer(
            $db: $db,
            $table: $db.conversations,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$SavedActionsTableAnnotationComposer
    extends Composer<_$AppDatabase, $SavedActionsTable> {
  $$SavedActionsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get itemKey =>
      $composableBuilder(column: $table.itemKey, builder: (column) => column);

  GeneratedColumn<String> get category =>
      $composableBuilder(column: $table.category, builder: (column) => column);

  GeneratedColumn<String> get status =>
      $composableBuilder(column: $table.status, builder: (column) => column);

  GeneratedColumn<String> get sourcePhrase => $composableBuilder(
    column: $table.sourcePhrase,
    builder: (column) => column,
  );

  GeneratedColumn<String> get displayText => $composableBuilder(
    column: $table.displayText,
    builder: (column) => column,
  );

  GeneratedColumn<String> get spokenText => $composableBuilder(
    column: $table.spokenText,
    builder: (column) => column,
  );

  GeneratedColumn<String> get actionDate => $composableBuilder(
    column: $table.actionDate,
    builder: (column) => column,
  );

  GeneratedColumn<String> get actionTime => $composableBuilder(
    column: $table.actionTime,
    builder: (column) => column,
  );

  GeneratedColumn<String> get amount =>
      $composableBuilder(column: $table.amount, builder: (column) => column);

  GeneratedColumn<String> get risk =>
      $composableBuilder(column: $table.risk, builder: (column) => column);

  GeneratedColumn<bool> get done =>
      $composableBuilder(column: $table.done, builder: (column) => column);

  GeneratedColumn<String> get checkedSource => $composableBuilder(
    column: $table.checkedSource,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get checkedAt =>
      $composableBuilder(column: $table.checkedAt, builder: (column) => column);

  GeneratedColumn<bool> get timeConfirmed => $composableBuilder(
    column: $table.timeConfirmed,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get remindToAsk => $composableBuilder(
    column: $table.remindToAsk,
    builder: (column) => column,
  );

  $$ConversationsTableAnnotationComposer get conversationId {
    final $$ConversationsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.conversationId,
      referencedTable: $db.conversations,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ConversationsTableAnnotationComposer(
            $db: $db,
            $table: $db.conversations,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  Expression<T> remindersRefs<T extends Object>(
    Expression<T> Function($$RemindersTableAnnotationComposer a) f,
  ) {
    final $$RemindersTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.reminders,
      getReferencedColumn: (t) => t.actionId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$RemindersTableAnnotationComposer(
            $db: $db,
            $table: $db.reminders,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$SavedActionsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $SavedActionsTable,
          SavedAction,
          $$SavedActionsTableFilterComposer,
          $$SavedActionsTableOrderingComposer,
          $$SavedActionsTableAnnotationComposer,
          $$SavedActionsTableCreateCompanionBuilder,
          $$SavedActionsTableUpdateCompanionBuilder,
          (SavedAction, $$SavedActionsTableReferences),
          SavedAction,
          PrefetchHooks Function({bool conversationId, bool remindersRefs})
        > {
  $$SavedActionsTableTableManager(_$AppDatabase db, $SavedActionsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer:
              () => $$SavedActionsTableFilterComposer($db: db, $table: table),
          createOrderingComposer:
              () => $$SavedActionsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer:
              () =>
                  $$SavedActionsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<int> conversationId = const Value.absent(),
                Value<String> itemKey = const Value.absent(),
                Value<String> category = const Value.absent(),
                Value<String> status = const Value.absent(),
                Value<String?> sourcePhrase = const Value.absent(),
                Value<String> displayText = const Value.absent(),
                Value<String> spokenText = const Value.absent(),
                Value<String?> actionDate = const Value.absent(),
                Value<String?> actionTime = const Value.absent(),
                Value<String?> amount = const Value.absent(),
                Value<String?> risk = const Value.absent(),
                Value<bool> done = const Value.absent(),
                Value<String?> checkedSource = const Value.absent(),
                Value<DateTime?> checkedAt = const Value.absent(),
                Value<bool> timeConfirmed = const Value.absent(),
                Value<bool> remindToAsk = const Value.absent(),
              }) => SavedActionsCompanion(
                id: id,
                conversationId: conversationId,
                itemKey: itemKey,
                category: category,
                status: status,
                sourcePhrase: sourcePhrase,
                displayText: displayText,
                spokenText: spokenText,
                actionDate: actionDate,
                actionTime: actionTime,
                amount: amount,
                risk: risk,
                done: done,
                checkedSource: checkedSource,
                checkedAt: checkedAt,
                timeConfirmed: timeConfirmed,
                remindToAsk: remindToAsk,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required int conversationId,
                required String itemKey,
                required String category,
                required String status,
                Value<String?> sourcePhrase = const Value.absent(),
                required String displayText,
                required String spokenText,
                Value<String?> actionDate = const Value.absent(),
                Value<String?> actionTime = const Value.absent(),
                Value<String?> amount = const Value.absent(),
                Value<String?> risk = const Value.absent(),
                Value<bool> done = const Value.absent(),
                Value<String?> checkedSource = const Value.absent(),
                Value<DateTime?> checkedAt = const Value.absent(),
                Value<bool> timeConfirmed = const Value.absent(),
                Value<bool> remindToAsk = const Value.absent(),
              }) => SavedActionsCompanion.insert(
                id: id,
                conversationId: conversationId,
                itemKey: itemKey,
                category: category,
                status: status,
                sourcePhrase: sourcePhrase,
                displayText: displayText,
                spokenText: spokenText,
                actionDate: actionDate,
                actionTime: actionTime,
                amount: amount,
                risk: risk,
                done: done,
                checkedSource: checkedSource,
                checkedAt: checkedAt,
                timeConfirmed: timeConfirmed,
                remindToAsk: remindToAsk,
              ),
          withReferenceMapper:
              (p0) =>
                  p0
                      .map(
                        (e) => (
                          e.readTable(table),
                          $$SavedActionsTableReferences(db, table, e),
                        ),
                      )
                      .toList(),
          prefetchHooksCallback: ({
            conversationId = false,
            remindersRefs = false,
          }) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [if (remindersRefs) db.reminders],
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
                  dynamic
                >
              >(state) {
                if (conversationId) {
                  state =
                      state.withJoin(
                            currentTable: table,
                            currentColumn: table.conversationId,
                            referencedTable: $$SavedActionsTableReferences
                                ._conversationIdTable(db),
                            referencedColumn:
                                $$SavedActionsTableReferences
                                    ._conversationIdTable(db)
                                    .id,
                          )
                          as T;
                }

                return state;
              },
              getPrefetchedDataCallback: (items) async {
                return [
                  if (remindersRefs)
                    await $_getPrefetchedData<
                      SavedAction,
                      $SavedActionsTable,
                      Reminder
                    >(
                      currentTable: table,
                      referencedTable: $$SavedActionsTableReferences
                          ._remindersRefsTable(db),
                      managerFromTypedResult:
                          (p0) =>
                              $$SavedActionsTableReferences(
                                db,
                                table,
                                p0,
                              ).remindersRefs,
                      referencedItemsForCurrentItem:
                          (item, referencedItems) => referencedItems.where(
                            (e) => e.actionId == item.id,
                          ),
                      typedResults: items,
                    ),
                ];
              },
            );
          },
        ),
      );
}

typedef $$SavedActionsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $SavedActionsTable,
      SavedAction,
      $$SavedActionsTableFilterComposer,
      $$SavedActionsTableOrderingComposer,
      $$SavedActionsTableAnnotationComposer,
      $$SavedActionsTableCreateCompanionBuilder,
      $$SavedActionsTableUpdateCompanionBuilder,
      (SavedAction, $$SavedActionsTableReferences),
      SavedAction,
      PrefetchHooks Function({bool conversationId, bool remindersRefs})
    >;
typedef $$RemindersTableCreateCompanionBuilder =
    RemindersCompanion Function({
      Value<int> id,
      required int actionId,
      required DateTime remindAt,
      Value<String> kind,
      Value<bool> fired,
    });
typedef $$RemindersTableUpdateCompanionBuilder =
    RemindersCompanion Function({
      Value<int> id,
      Value<int> actionId,
      Value<DateTime> remindAt,
      Value<String> kind,
      Value<bool> fired,
    });

final class $$RemindersTableReferences
    extends BaseReferences<_$AppDatabase, $RemindersTable, Reminder> {
  $$RemindersTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static $SavedActionsTable _actionIdTable(_$AppDatabase db) =>
      db.savedActions.createAlias(
        $_aliasNameGenerator(db.reminders.actionId, db.savedActions.id),
      );

  $$SavedActionsTableProcessedTableManager get actionId {
    final $_column = $_itemColumn<int>('action_id')!;

    final manager = $$SavedActionsTableTableManager(
      $_db,
      $_db.savedActions,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_actionIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }
}

class $$RemindersTableFilterComposer
    extends Composer<_$AppDatabase, $RemindersTable> {
  $$RemindersTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get remindAt => $composableBuilder(
    column: $table.remindAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get kind => $composableBuilder(
    column: $table.kind,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get fired => $composableBuilder(
    column: $table.fired,
    builder: (column) => ColumnFilters(column),
  );

  $$SavedActionsTableFilterComposer get actionId {
    final $$SavedActionsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.actionId,
      referencedTable: $db.savedActions,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$SavedActionsTableFilterComposer(
            $db: $db,
            $table: $db.savedActions,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$RemindersTableOrderingComposer
    extends Composer<_$AppDatabase, $RemindersTable> {
  $$RemindersTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get remindAt => $composableBuilder(
    column: $table.remindAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get kind => $composableBuilder(
    column: $table.kind,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get fired => $composableBuilder(
    column: $table.fired,
    builder: (column) => ColumnOrderings(column),
  );

  $$SavedActionsTableOrderingComposer get actionId {
    final $$SavedActionsTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.actionId,
      referencedTable: $db.savedActions,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$SavedActionsTableOrderingComposer(
            $db: $db,
            $table: $db.savedActions,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$RemindersTableAnnotationComposer
    extends Composer<_$AppDatabase, $RemindersTable> {
  $$RemindersTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<DateTime> get remindAt =>
      $composableBuilder(column: $table.remindAt, builder: (column) => column);

  GeneratedColumn<String> get kind =>
      $composableBuilder(column: $table.kind, builder: (column) => column);

  GeneratedColumn<bool> get fired =>
      $composableBuilder(column: $table.fired, builder: (column) => column);

  $$SavedActionsTableAnnotationComposer get actionId {
    final $$SavedActionsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.actionId,
      referencedTable: $db.savedActions,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$SavedActionsTableAnnotationComposer(
            $db: $db,
            $table: $db.savedActions,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$RemindersTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $RemindersTable,
          Reminder,
          $$RemindersTableFilterComposer,
          $$RemindersTableOrderingComposer,
          $$RemindersTableAnnotationComposer,
          $$RemindersTableCreateCompanionBuilder,
          $$RemindersTableUpdateCompanionBuilder,
          (Reminder, $$RemindersTableReferences),
          Reminder,
          PrefetchHooks Function({bool actionId})
        > {
  $$RemindersTableTableManager(_$AppDatabase db, $RemindersTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer:
              () => $$RemindersTableFilterComposer($db: db, $table: table),
          createOrderingComposer:
              () => $$RemindersTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer:
              () => $$RemindersTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<int> actionId = const Value.absent(),
                Value<DateTime> remindAt = const Value.absent(),
                Value<String> kind = const Value.absent(),
                Value<bool> fired = const Value.absent(),
              }) => RemindersCompanion(
                id: id,
                actionId: actionId,
                remindAt: remindAt,
                kind: kind,
                fired: fired,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required int actionId,
                required DateTime remindAt,
                Value<String> kind = const Value.absent(),
                Value<bool> fired = const Value.absent(),
              }) => RemindersCompanion.insert(
                id: id,
                actionId: actionId,
                remindAt: remindAt,
                kind: kind,
                fired: fired,
              ),
          withReferenceMapper:
              (p0) =>
                  p0
                      .map(
                        (e) => (
                          e.readTable(table),
                          $$RemindersTableReferences(db, table, e),
                        ),
                      )
                      .toList(),
          prefetchHooksCallback: ({actionId = false}) {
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
                  dynamic
                >
              >(state) {
                if (actionId) {
                  state =
                      state.withJoin(
                            currentTable: table,
                            currentColumn: table.actionId,
                            referencedTable: $$RemindersTableReferences
                                ._actionIdTable(db),
                            referencedColumn:
                                $$RemindersTableReferences
                                    ._actionIdTable(db)
                                    .id,
                          )
                          as T;
                }

                return state;
              },
              getPrefetchedDataCallback: (items) async {
                return [];
              },
            );
          },
        ),
      );
}

typedef $$RemindersTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $RemindersTable,
      Reminder,
      $$RemindersTableFilterComposer,
      $$RemindersTableOrderingComposer,
      $$RemindersTableAnnotationComposer,
      $$RemindersTableCreateCompanionBuilder,
      $$RemindersTableUpdateCompanionBuilder,
      (Reminder, $$RemindersTableReferences),
      Reminder,
      PrefetchHooks Function({bool actionId})
    >;
typedef $$AppSettingsTableCreateCompanionBuilder =
    AppSettingsCompanion Function({
      required String key,
      required String value,
      Value<int> rowid,
    });
typedef $$AppSettingsTableUpdateCompanionBuilder =
    AppSettingsCompanion Function({
      Value<String> key,
      Value<String> value,
      Value<int> rowid,
    });

class $$AppSettingsTableFilterComposer
    extends Composer<_$AppDatabase, $AppSettingsTable> {
  $$AppSettingsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get key => $composableBuilder(
    column: $table.key,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get value => $composableBuilder(
    column: $table.value,
    builder: (column) => ColumnFilters(column),
  );
}

class $$AppSettingsTableOrderingComposer
    extends Composer<_$AppDatabase, $AppSettingsTable> {
  $$AppSettingsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get key => $composableBuilder(
    column: $table.key,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get value => $composableBuilder(
    column: $table.value,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$AppSettingsTableAnnotationComposer
    extends Composer<_$AppDatabase, $AppSettingsTable> {
  $$AppSettingsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get key =>
      $composableBuilder(column: $table.key, builder: (column) => column);

  GeneratedColumn<String> get value =>
      $composableBuilder(column: $table.value, builder: (column) => column);
}

class $$AppSettingsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $AppSettingsTable,
          AppSetting,
          $$AppSettingsTableFilterComposer,
          $$AppSettingsTableOrderingComposer,
          $$AppSettingsTableAnnotationComposer,
          $$AppSettingsTableCreateCompanionBuilder,
          $$AppSettingsTableUpdateCompanionBuilder,
          (
            AppSetting,
            BaseReferences<_$AppDatabase, $AppSettingsTable, AppSetting>,
          ),
          AppSetting,
          PrefetchHooks Function()
        > {
  $$AppSettingsTableTableManager(_$AppDatabase db, $AppSettingsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer:
              () => $$AppSettingsTableFilterComposer($db: db, $table: table),
          createOrderingComposer:
              () => $$AppSettingsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer:
              () =>
                  $$AppSettingsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> key = const Value.absent(),
                Value<String> value = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => AppSettingsCompanion(key: key, value: value, rowid: rowid),
          createCompanionCallback:
              ({
                required String key,
                required String value,
                Value<int> rowid = const Value.absent(),
              }) => AppSettingsCompanion.insert(
                key: key,
                value: value,
                rowid: rowid,
              ),
          withReferenceMapper:
              (p0) =>
                  p0
                      .map(
                        (e) => (
                          e.readTable(table),
                          BaseReferences(db, table, e),
                        ),
                      )
                      .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$AppSettingsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $AppSettingsTable,
      AppSetting,
      $$AppSettingsTableFilterComposer,
      $$AppSettingsTableOrderingComposer,
      $$AppSettingsTableAnnotationComposer,
      $$AppSettingsTableCreateCompanionBuilder,
      $$AppSettingsTableUpdateCompanionBuilder,
      (
        AppSetting,
        BaseReferences<_$AppDatabase, $AppSettingsTable, AppSetting>,
      ),
      AppSetting,
      PrefetchHooks Function()
    >;

class $AppDatabaseManager {
  final _$AppDatabase _db;
  $AppDatabaseManager(this._db);
  $$ConversationsTableTableManager get conversations =>
      $$ConversationsTableTableManager(_db, _db.conversations);
  $$SavedActionsTableTableManager get savedActions =>
      $$SavedActionsTableTableManager(_db, _db.savedActions);
  $$RemindersTableTableManager get reminders =>
      $$RemindersTableTableManager(_db, _db.reminders);
  $$AppSettingsTableTableManager get appSettings =>
      $$AppSettingsTableTableManager(_db, _db.appSettings);
}
