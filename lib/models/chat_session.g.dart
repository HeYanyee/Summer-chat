// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'chat_session.dart';

// **************************************************************************
// _IsarCollectionGenerator
// **************************************************************************

// coverage:ignore-file
// ignore_for_file: duplicate_ignore, invalid_use_of_protected_member, lines_longer_than_80_chars, constant_identifier_names, avoid_js_rounded_ints, no_leading_underscores_for_local_identifiers, require_trailing_commas, unnecessary_parenthesis, unnecessary_raw_strings, unnecessary_null_in_if_null_operators, library_private_types_in_public_api, prefer_const_constructors
// ignore_for_file: type=lint

extension GetChatSessionCollection on Isar {
  IsarCollection<int, ChatSession> get chatSessions => this.collection();
}

final ChatSessionSchema = IsarGeneratedSchema(
  schema: IsarSchema(
    name: 'ChatSession',
    idName: 'id',
    embedded: false,
    properties: [
      IsarPropertySchema(name: 'title', type: IsarType.string),
      IsarPropertySchema(name: 'messages', type: IsarType.longList),
      IsarPropertySchema(name: 'systemPrompt', type: IsarType.string),
      IsarPropertySchema(name: 'enabledTools', type: IsarType.bool),
      IsarPropertySchema(name: 'isCharacterSession', type: IsarType.bool),
      IsarPropertySchema(name: 'character', type: IsarType.string),
      IsarPropertySchema(name: 'lastMsgContent', type: IsarType.string),
      IsarPropertySchema(name: 'lastMsgTime', type: IsarType.dateTime),
      IsarPropertySchema(name: 'catchingId', type: IsarType.long),
      IsarPropertySchema(name: 'apiSource', type: IsarType.string),
      IsarPropertySchema(name: 'temperature', type: IsarType.double),
      IsarPropertySchema(name: 'maxContextLength', type: IsarType.long),
      IsarPropertySchema(name: 'topP', type: IsarType.double),
      IsarPropertySchema(name: 'frequencyPenalty', type: IsarType.double),
      IsarPropertySchema(name: 'presencePenalty', type: IsarType.double),
      IsarPropertySchema(name: 'streamResponse', type: IsarType.bool),
      IsarPropertySchema(name: 'maxTokens', type: IsarType.long),
      IsarPropertySchema(name: 'includeThinking', type: IsarType.bool),
    ],
    indexes: [
      IsarIndexSchema(
        name: 'character',
        properties: ["character"],
        unique: false,
        hash: false,
      ),
    ],
  ),
  converter: IsarObjectConverter<int, ChatSession>(
    serialize: serializeChatSession,
    deserialize: deserializeChatSession,
    deserializeProperty: deserializeChatSessionProp,
  ),
  getEmbeddedSchemas: () => [],
);

@isarProtected
int serializeChatSession(IsarWriter writer, ChatSession object) {
  IsarCore.writeString(writer, 1, object.title);
  {
    final list = object.messages;
    final listWriter = IsarCore.beginList(writer, 2, list.length);
    for (var i = 0; i < list.length; i++) {
      IsarCore.writeLong(listWriter, i, list[i]);
    }
    IsarCore.endList(writer, listWriter);
  }
  IsarCore.writeString(writer, 3, object.systemPrompt);
  IsarCore.writeBool(writer, 4, value: object.enabledTools);
  IsarCore.writeBool(writer, 5, value: object.isCharacterSession);
  {
    final value = object.character;
    if (value == null) {
      IsarCore.writeNull(writer, 6);
    } else {
      IsarCore.writeString(writer, 6, value);
    }
  }
  {
    final value = object.lastMsgContent;
    if (value == null) {
      IsarCore.writeNull(writer, 7);
    } else {
      IsarCore.writeString(writer, 7, value);
    }
  }
  IsarCore.writeLong(
    writer,
    8,
    object.lastMsgTime?.toUtc().microsecondsSinceEpoch ?? -9223372036854775808,
  );
  IsarCore.writeLong(writer, 9, object.catchingId ?? -9223372036854775808);
  IsarCore.writeString(writer, 10, object.apiSource);
  IsarCore.writeDouble(writer, 11, object.temperature);
  IsarCore.writeLong(writer, 12, object.maxContextLength);
  IsarCore.writeDouble(writer, 13, object.topP);
  IsarCore.writeDouble(writer, 14, object.frequencyPenalty);
  IsarCore.writeDouble(writer, 15, object.presencePenalty);
  IsarCore.writeBool(writer, 16, value: object.streamResponse);
  IsarCore.writeLong(writer, 17, object.maxTokens);
  IsarCore.writeBool(writer, 18, value: object.includeThinking);
  return object.id;
}

@isarProtected
ChatSession deserializeChatSession(IsarReader reader) {
  final int _id;
  _id = IsarCore.readId(reader);
  final String _title;
  _title = IsarCore.readString(reader, 1) ?? "新对话";
  final String _systemPrompt;
  _systemPrompt =
      IsarCore.readString(reader, 3) ?? "You are a helpful assistant.";
  final bool _enabledTools;
  _enabledTools = IsarCore.readBool(reader, 4);
  final bool _isCharacterSession;
  _isCharacterSession = IsarCore.readBool(reader, 5);
  final String? _character;
  _character = IsarCore.readString(reader, 6);
  final String? _lastMsgContent;
  _lastMsgContent = IsarCore.readString(reader, 7);
  final DateTime? _lastMsgTime;
  {
    final value = IsarCore.readLong(reader, 8);
    if (value == -9223372036854775808) {
      _lastMsgTime = null;
    } else {
      _lastMsgTime = DateTime.fromMicrosecondsSinceEpoch(
        value,
        isUtc: true,
      ).toLocal();
    }
  }
  final String _apiSource;
  _apiSource = IsarCore.readString(reader, 10) ?? "暂未设置";
  final double _temperature;
  {
    final value = IsarCore.readDouble(reader, 11);
    if (value.isNaN) {
      _temperature = 0.7;
    } else {
      _temperature = value;
    }
  }
  final int _maxContextLength;
  {
    final value = IsarCore.readLong(reader, 12);
    if (value == -9223372036854775808) {
      _maxContextLength = 20;
    } else {
      _maxContextLength = value;
    }
  }
  final double _topP;
  {
    final value = IsarCore.readDouble(reader, 13);
    if (value.isNaN) {
      _topP = 0.9;
    } else {
      _topP = value;
    }
  }
  final double _frequencyPenalty;
  {
    final value = IsarCore.readDouble(reader, 14);
    if (value.isNaN) {
      _frequencyPenalty = 0.0;
    } else {
      _frequencyPenalty = value;
    }
  }
  final double _presencePenalty;
  {
    final value = IsarCore.readDouble(reader, 15);
    if (value.isNaN) {
      _presencePenalty = 0.0;
    } else {
      _presencePenalty = value;
    }
  }
  final bool _streamResponse;
  {
    if (IsarCore.readNull(reader, 16)) {
      _streamResponse = true;
    } else {
      _streamResponse = IsarCore.readBool(reader, 16);
    }
  }
  final int _maxTokens;
  {
    final value = IsarCore.readLong(reader, 17);
    if (value == -9223372036854775808) {
      _maxTokens = 2000;
    } else {
      _maxTokens = value;
    }
  }
  final bool _includeThinking;
  _includeThinking = IsarCore.readBool(reader, 18);
  final object = ChatSession(
    id: _id,
    title: _title,
    systemPrompt: _systemPrompt,
    enabledTools: _enabledTools,
    isCharacterSession: _isCharacterSession,
    character: _character,
    lastMsgContent: _lastMsgContent,
    lastMsgTime: _lastMsgTime,
    apiSource: _apiSource,
    temperature: _temperature,
    maxContextLength: _maxContextLength,
    topP: _topP,
    frequencyPenalty: _frequencyPenalty,
    presencePenalty: _presencePenalty,
    streamResponse: _streamResponse,
    maxTokens: _maxTokens,
    includeThinking: _includeThinking,
  );
  {
    final value = IsarCore.readLong(reader, 9);
    if (value == -9223372036854775808) {
      object.catchingId = null;
    } else {
      object.catchingId = value;
    }
  }
  return object;
}

@isarProtected
dynamic deserializeChatSessionProp(IsarReader reader, int property) {
  switch (property) {
    case 0:
      return IsarCore.readId(reader);
    case 1:
      return IsarCore.readString(reader, 1) ?? "新对话";
    case 2:
      {
        final length = IsarCore.readList(reader, 2, IsarCore.readerPtrPtr);
        {
          final reader = IsarCore.readerPtr;
          if (reader.isNull) {
            return const <int>[];
          } else {
            final list = List<int>.filled(
              length,
              -9223372036854775808,
              growable: true,
            );
            for (var i = 0; i < length; i++) {
              list[i] = IsarCore.readLong(reader, i);
            }
            IsarCore.freeReader(reader);
            return list;
          }
        }
      }
    case 3:
      return IsarCore.readString(reader, 3) ?? "You are a helpful assistant.";
    case 4:
      return IsarCore.readBool(reader, 4);
    case 5:
      return IsarCore.readBool(reader, 5);
    case 6:
      return IsarCore.readString(reader, 6);
    case 7:
      return IsarCore.readString(reader, 7);
    case 8:
      {
        final value = IsarCore.readLong(reader, 8);
        if (value == -9223372036854775808) {
          return null;
        } else {
          return DateTime.fromMicrosecondsSinceEpoch(
            value,
            isUtc: true,
          ).toLocal();
        }
      }
    case 9:
      {
        final value = IsarCore.readLong(reader, 9);
        if (value == -9223372036854775808) {
          return null;
        } else {
          return value;
        }
      }
    case 10:
      return IsarCore.readString(reader, 10) ?? "暂未设置";
    case 11:
      {
        final value = IsarCore.readDouble(reader, 11);
        if (value.isNaN) {
          return 0.7;
        } else {
          return value;
        }
      }
    case 12:
      {
        final value = IsarCore.readLong(reader, 12);
        if (value == -9223372036854775808) {
          return 20;
        } else {
          return value;
        }
      }
    case 13:
      {
        final value = IsarCore.readDouble(reader, 13);
        if (value.isNaN) {
          return 0.9;
        } else {
          return value;
        }
      }
    case 14:
      {
        final value = IsarCore.readDouble(reader, 14);
        if (value.isNaN) {
          return 0.0;
        } else {
          return value;
        }
      }
    case 15:
      {
        final value = IsarCore.readDouble(reader, 15);
        if (value.isNaN) {
          return 0.0;
        } else {
          return value;
        }
      }
    case 16:
      {
        if (IsarCore.readNull(reader, 16)) {
          return true;
        } else {
          return IsarCore.readBool(reader, 16);
        }
      }
    case 17:
      {
        final value = IsarCore.readLong(reader, 17);
        if (value == -9223372036854775808) {
          return 2000;
        } else {
          return value;
        }
      }
    case 18:
      return IsarCore.readBool(reader, 18);
    default:
      throw ArgumentError('Unknown property: $property');
  }
}

sealed class _ChatSessionUpdate {
  bool call({
    required int id,
    String? title,
    String? systemPrompt,
    bool? enabledTools,
    bool? isCharacterSession,
    String? character,
    String? lastMsgContent,
    DateTime? lastMsgTime,
    int? catchingId,
    String? apiSource,
    double? temperature,
    int? maxContextLength,
    double? topP,
    double? frequencyPenalty,
    double? presencePenalty,
    bool? streamResponse,
    int? maxTokens,
    bool? includeThinking,
  });
}

class _ChatSessionUpdateImpl implements _ChatSessionUpdate {
  const _ChatSessionUpdateImpl(this.collection);

  final IsarCollection<int, ChatSession> collection;

  @override
  bool call({
    required int id,
    Object? title = ignore,
    Object? systemPrompt = ignore,
    Object? enabledTools = ignore,
    Object? isCharacterSession = ignore,
    Object? character = ignore,
    Object? lastMsgContent = ignore,
    Object? lastMsgTime = ignore,
    Object? catchingId = ignore,
    Object? apiSource = ignore,
    Object? temperature = ignore,
    Object? maxContextLength = ignore,
    Object? topP = ignore,
    Object? frequencyPenalty = ignore,
    Object? presencePenalty = ignore,
    Object? streamResponse = ignore,
    Object? maxTokens = ignore,
    Object? includeThinking = ignore,
  }) {
    return collection.updateProperties(
          [id],
          {
            if (title != ignore) 1: title as String?,
            if (systemPrompt != ignore) 3: systemPrompt as String?,
            if (enabledTools != ignore) 4: enabledTools as bool?,
            if (isCharacterSession != ignore) 5: isCharacterSession as bool?,
            if (character != ignore) 6: character as String?,
            if (lastMsgContent != ignore) 7: lastMsgContent as String?,
            if (lastMsgTime != ignore) 8: lastMsgTime as DateTime?,
            if (catchingId != ignore) 9: catchingId as int?,
            if (apiSource != ignore) 10: apiSource as String?,
            if (temperature != ignore) 11: temperature as double?,
            if (maxContextLength != ignore) 12: maxContextLength as int?,
            if (topP != ignore) 13: topP as double?,
            if (frequencyPenalty != ignore) 14: frequencyPenalty as double?,
            if (presencePenalty != ignore) 15: presencePenalty as double?,
            if (streamResponse != ignore) 16: streamResponse as bool?,
            if (maxTokens != ignore) 17: maxTokens as int?,
            if (includeThinking != ignore) 18: includeThinking as bool?,
          },
        ) >
        0;
  }
}

sealed class _ChatSessionUpdateAll {
  int call({
    required List<int> id,
    String? title,
    String? systemPrompt,
    bool? enabledTools,
    bool? isCharacterSession,
    String? character,
    String? lastMsgContent,
    DateTime? lastMsgTime,
    int? catchingId,
    String? apiSource,
    double? temperature,
    int? maxContextLength,
    double? topP,
    double? frequencyPenalty,
    double? presencePenalty,
    bool? streamResponse,
    int? maxTokens,
    bool? includeThinking,
  });
}

class _ChatSessionUpdateAllImpl implements _ChatSessionUpdateAll {
  const _ChatSessionUpdateAllImpl(this.collection);

  final IsarCollection<int, ChatSession> collection;

  @override
  int call({
    required List<int> id,
    Object? title = ignore,
    Object? systemPrompt = ignore,
    Object? enabledTools = ignore,
    Object? isCharacterSession = ignore,
    Object? character = ignore,
    Object? lastMsgContent = ignore,
    Object? lastMsgTime = ignore,
    Object? catchingId = ignore,
    Object? apiSource = ignore,
    Object? temperature = ignore,
    Object? maxContextLength = ignore,
    Object? topP = ignore,
    Object? frequencyPenalty = ignore,
    Object? presencePenalty = ignore,
    Object? streamResponse = ignore,
    Object? maxTokens = ignore,
    Object? includeThinking = ignore,
  }) {
    return collection.updateProperties(id, {
      if (title != ignore) 1: title as String?,
      if (systemPrompt != ignore) 3: systemPrompt as String?,
      if (enabledTools != ignore) 4: enabledTools as bool?,
      if (isCharacterSession != ignore) 5: isCharacterSession as bool?,
      if (character != ignore) 6: character as String?,
      if (lastMsgContent != ignore) 7: lastMsgContent as String?,
      if (lastMsgTime != ignore) 8: lastMsgTime as DateTime?,
      if (catchingId != ignore) 9: catchingId as int?,
      if (apiSource != ignore) 10: apiSource as String?,
      if (temperature != ignore) 11: temperature as double?,
      if (maxContextLength != ignore) 12: maxContextLength as int?,
      if (topP != ignore) 13: topP as double?,
      if (frequencyPenalty != ignore) 14: frequencyPenalty as double?,
      if (presencePenalty != ignore) 15: presencePenalty as double?,
      if (streamResponse != ignore) 16: streamResponse as bool?,
      if (maxTokens != ignore) 17: maxTokens as int?,
      if (includeThinking != ignore) 18: includeThinking as bool?,
    });
  }
}

extension ChatSessionUpdate on IsarCollection<int, ChatSession> {
  _ChatSessionUpdate get update => _ChatSessionUpdateImpl(this);

  _ChatSessionUpdateAll get updateAll => _ChatSessionUpdateAllImpl(this);
}

sealed class _ChatSessionQueryUpdate {
  int call({
    String? title,
    String? systemPrompt,
    bool? enabledTools,
    bool? isCharacterSession,
    String? character,
    String? lastMsgContent,
    DateTime? lastMsgTime,
    int? catchingId,
    String? apiSource,
    double? temperature,
    int? maxContextLength,
    double? topP,
    double? frequencyPenalty,
    double? presencePenalty,
    bool? streamResponse,
    int? maxTokens,
    bool? includeThinking,
  });
}

class _ChatSessionQueryUpdateImpl implements _ChatSessionQueryUpdate {
  const _ChatSessionQueryUpdateImpl(this.query, {this.limit});

  final IsarQuery<ChatSession> query;
  final int? limit;

  @override
  int call({
    Object? title = ignore,
    Object? systemPrompt = ignore,
    Object? enabledTools = ignore,
    Object? isCharacterSession = ignore,
    Object? character = ignore,
    Object? lastMsgContent = ignore,
    Object? lastMsgTime = ignore,
    Object? catchingId = ignore,
    Object? apiSource = ignore,
    Object? temperature = ignore,
    Object? maxContextLength = ignore,
    Object? topP = ignore,
    Object? frequencyPenalty = ignore,
    Object? presencePenalty = ignore,
    Object? streamResponse = ignore,
    Object? maxTokens = ignore,
    Object? includeThinking = ignore,
  }) {
    return query.updateProperties(limit: limit, {
      if (title != ignore) 1: title as String?,
      if (systemPrompt != ignore) 3: systemPrompt as String?,
      if (enabledTools != ignore) 4: enabledTools as bool?,
      if (isCharacterSession != ignore) 5: isCharacterSession as bool?,
      if (character != ignore) 6: character as String?,
      if (lastMsgContent != ignore) 7: lastMsgContent as String?,
      if (lastMsgTime != ignore) 8: lastMsgTime as DateTime?,
      if (catchingId != ignore) 9: catchingId as int?,
      if (apiSource != ignore) 10: apiSource as String?,
      if (temperature != ignore) 11: temperature as double?,
      if (maxContextLength != ignore) 12: maxContextLength as int?,
      if (topP != ignore) 13: topP as double?,
      if (frequencyPenalty != ignore) 14: frequencyPenalty as double?,
      if (presencePenalty != ignore) 15: presencePenalty as double?,
      if (streamResponse != ignore) 16: streamResponse as bool?,
      if (maxTokens != ignore) 17: maxTokens as int?,
      if (includeThinking != ignore) 18: includeThinking as bool?,
    });
  }
}

extension ChatSessionQueryUpdate on IsarQuery<ChatSession> {
  _ChatSessionQueryUpdate get updateFirst =>
      _ChatSessionQueryUpdateImpl(this, limit: 1);

  _ChatSessionQueryUpdate get updateAll => _ChatSessionQueryUpdateImpl(this);
}

class _ChatSessionQueryBuilderUpdateImpl implements _ChatSessionQueryUpdate {
  const _ChatSessionQueryBuilderUpdateImpl(this.query, {this.limit});

  final QueryBuilder<ChatSession, ChatSession, QOperations> query;
  final int? limit;

  @override
  int call({
    Object? title = ignore,
    Object? systemPrompt = ignore,
    Object? enabledTools = ignore,
    Object? isCharacterSession = ignore,
    Object? character = ignore,
    Object? lastMsgContent = ignore,
    Object? lastMsgTime = ignore,
    Object? catchingId = ignore,
    Object? apiSource = ignore,
    Object? temperature = ignore,
    Object? maxContextLength = ignore,
    Object? topP = ignore,
    Object? frequencyPenalty = ignore,
    Object? presencePenalty = ignore,
    Object? streamResponse = ignore,
    Object? maxTokens = ignore,
    Object? includeThinking = ignore,
  }) {
    final q = query.build();
    try {
      return q.updateProperties(limit: limit, {
        if (title != ignore) 1: title as String?,
        if (systemPrompt != ignore) 3: systemPrompt as String?,
        if (enabledTools != ignore) 4: enabledTools as bool?,
        if (isCharacterSession != ignore) 5: isCharacterSession as bool?,
        if (character != ignore) 6: character as String?,
        if (lastMsgContent != ignore) 7: lastMsgContent as String?,
        if (lastMsgTime != ignore) 8: lastMsgTime as DateTime?,
        if (catchingId != ignore) 9: catchingId as int?,
        if (apiSource != ignore) 10: apiSource as String?,
        if (temperature != ignore) 11: temperature as double?,
        if (maxContextLength != ignore) 12: maxContextLength as int?,
        if (topP != ignore) 13: topP as double?,
        if (frequencyPenalty != ignore) 14: frequencyPenalty as double?,
        if (presencePenalty != ignore) 15: presencePenalty as double?,
        if (streamResponse != ignore) 16: streamResponse as bool?,
        if (maxTokens != ignore) 17: maxTokens as int?,
        if (includeThinking != ignore) 18: includeThinking as bool?,
      });
    } finally {
      q.close();
    }
  }
}

extension ChatSessionQueryBuilderUpdate
    on QueryBuilder<ChatSession, ChatSession, QOperations> {
  _ChatSessionQueryUpdate get updateFirst =>
      _ChatSessionQueryBuilderUpdateImpl(this, limit: 1);

  _ChatSessionQueryUpdate get updateAll =>
      _ChatSessionQueryBuilderUpdateImpl(this);
}

extension ChatSessionQueryFilter
    on QueryBuilder<ChatSession, ChatSession, QFilterCondition> {
  QueryBuilder<ChatSession, ChatSession, QAfterFilterCondition> idEqualTo(
    int value,
  ) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        EqualCondition(property: 0, value: value),
      );
    });
  }

  QueryBuilder<ChatSession, ChatSession, QAfterFilterCondition> idGreaterThan(
    int value,
  ) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        GreaterCondition(property: 0, value: value),
      );
    });
  }

  QueryBuilder<ChatSession, ChatSession, QAfterFilterCondition>
  idGreaterThanOrEqualTo(int value) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        GreaterOrEqualCondition(property: 0, value: value),
      );
    });
  }

  QueryBuilder<ChatSession, ChatSession, QAfterFilterCondition> idLessThan(
    int value,
  ) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(LessCondition(property: 0, value: value));
    });
  }

  QueryBuilder<ChatSession, ChatSession, QAfterFilterCondition>
  idLessThanOrEqualTo(int value) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        LessOrEqualCondition(property: 0, value: value),
      );
    });
  }

  QueryBuilder<ChatSession, ChatSession, QAfterFilterCondition> idBetween(
    int lower,
    int upper,
  ) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        BetweenCondition(property: 0, lower: lower, upper: upper),
      );
    });
  }

  QueryBuilder<ChatSession, ChatSession, QAfterFilterCondition> titleEqualTo(
    String value, {
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        EqualCondition(property: 1, value: value, caseSensitive: caseSensitive),
      );
    });
  }

  QueryBuilder<ChatSession, ChatSession, QAfterFilterCondition>
  titleGreaterThan(String value, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        GreaterCondition(
          property: 1,
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<ChatSession, ChatSession, QAfterFilterCondition>
  titleGreaterThanOrEqualTo(String value, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        GreaterOrEqualCondition(
          property: 1,
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<ChatSession, ChatSession, QAfterFilterCondition> titleLessThan(
    String value, {
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        LessCondition(property: 1, value: value, caseSensitive: caseSensitive),
      );
    });
  }

  QueryBuilder<ChatSession, ChatSession, QAfterFilterCondition>
  titleLessThanOrEqualTo(String value, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        LessOrEqualCondition(
          property: 1,
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<ChatSession, ChatSession, QAfterFilterCondition> titleBetween(
    String lower,
    String upper, {
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        BetweenCondition(
          property: 1,
          lower: lower,
          upper: upper,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<ChatSession, ChatSession, QAfterFilterCondition> titleStartsWith(
    String value, {
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        StartsWithCondition(
          property: 1,
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<ChatSession, ChatSession, QAfterFilterCondition> titleEndsWith(
    String value, {
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        EndsWithCondition(
          property: 1,
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<ChatSession, ChatSession, QAfterFilterCondition> titleContains(
    String value, {
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        ContainsCondition(
          property: 1,
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<ChatSession, ChatSession, QAfterFilterCondition> titleMatches(
    String pattern, {
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        MatchesCondition(
          property: 1,
          wildcard: pattern,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<ChatSession, ChatSession, QAfterFilterCondition> titleIsEmpty() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        const EqualCondition(property: 1, value: ''),
      );
    });
  }

  QueryBuilder<ChatSession, ChatSession, QAfterFilterCondition>
  titleIsNotEmpty() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        const GreaterCondition(property: 1, value: ''),
      );
    });
  }

  QueryBuilder<ChatSession, ChatSession, QAfterFilterCondition>
  messagesElementEqualTo(int value) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        EqualCondition(property: 2, value: value),
      );
    });
  }

  QueryBuilder<ChatSession, ChatSession, QAfterFilterCondition>
  messagesElementGreaterThan(int value) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        GreaterCondition(property: 2, value: value),
      );
    });
  }

  QueryBuilder<ChatSession, ChatSession, QAfterFilterCondition>
  messagesElementGreaterThanOrEqualTo(int value) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        GreaterOrEqualCondition(property: 2, value: value),
      );
    });
  }

  QueryBuilder<ChatSession, ChatSession, QAfterFilterCondition>
  messagesElementLessThan(int value) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(LessCondition(property: 2, value: value));
    });
  }

  QueryBuilder<ChatSession, ChatSession, QAfterFilterCondition>
  messagesElementLessThanOrEqualTo(int value) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        LessOrEqualCondition(property: 2, value: value),
      );
    });
  }

  QueryBuilder<ChatSession, ChatSession, QAfterFilterCondition>
  messagesElementBetween(int lower, int upper) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        BetweenCondition(property: 2, lower: lower, upper: upper),
      );
    });
  }

  QueryBuilder<ChatSession, ChatSession, QAfterFilterCondition>
  messagesIsEmpty() {
    return not().messagesIsNotEmpty();
  }

  QueryBuilder<ChatSession, ChatSession, QAfterFilterCondition>
  messagesIsNotEmpty() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        const GreaterOrEqualCondition(property: 2, value: null),
      );
    });
  }

  QueryBuilder<ChatSession, ChatSession, QAfterFilterCondition>
  systemPromptEqualTo(String value, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        EqualCondition(property: 3, value: value, caseSensitive: caseSensitive),
      );
    });
  }

  QueryBuilder<ChatSession, ChatSession, QAfterFilterCondition>
  systemPromptGreaterThan(String value, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        GreaterCondition(
          property: 3,
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<ChatSession, ChatSession, QAfterFilterCondition>
  systemPromptGreaterThanOrEqualTo(String value, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        GreaterOrEqualCondition(
          property: 3,
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<ChatSession, ChatSession, QAfterFilterCondition>
  systemPromptLessThan(String value, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        LessCondition(property: 3, value: value, caseSensitive: caseSensitive),
      );
    });
  }

  QueryBuilder<ChatSession, ChatSession, QAfterFilterCondition>
  systemPromptLessThanOrEqualTo(String value, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        LessOrEqualCondition(
          property: 3,
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<ChatSession, ChatSession, QAfterFilterCondition>
  systemPromptBetween(String lower, String upper, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        BetweenCondition(
          property: 3,
          lower: lower,
          upper: upper,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<ChatSession, ChatSession, QAfterFilterCondition>
  systemPromptStartsWith(String value, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        StartsWithCondition(
          property: 3,
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<ChatSession, ChatSession, QAfterFilterCondition>
  systemPromptEndsWith(String value, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        EndsWithCondition(
          property: 3,
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<ChatSession, ChatSession, QAfterFilterCondition>
  systemPromptContains(String value, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        ContainsCondition(
          property: 3,
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<ChatSession, ChatSession, QAfterFilterCondition>
  systemPromptMatches(String pattern, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        MatchesCondition(
          property: 3,
          wildcard: pattern,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<ChatSession, ChatSession, QAfterFilterCondition>
  systemPromptIsEmpty() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        const EqualCondition(property: 3, value: ''),
      );
    });
  }

  QueryBuilder<ChatSession, ChatSession, QAfterFilterCondition>
  systemPromptIsNotEmpty() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        const GreaterCondition(property: 3, value: ''),
      );
    });
  }

  QueryBuilder<ChatSession, ChatSession, QAfterFilterCondition>
  enabledToolsEqualTo(bool value) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        EqualCondition(property: 4, value: value),
      );
    });
  }

  QueryBuilder<ChatSession, ChatSession, QAfterFilterCondition>
  isCharacterSessionEqualTo(bool value) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        EqualCondition(property: 5, value: value),
      );
    });
  }

  QueryBuilder<ChatSession, ChatSession, QAfterFilterCondition>
  characterIsNull() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(const IsNullCondition(property: 6));
    });
  }

  QueryBuilder<ChatSession, ChatSession, QAfterFilterCondition>
  characterIsNotNull() {
    return QueryBuilder.apply(not(), (query) {
      return query.addFilterCondition(const IsNullCondition(property: 6));
    });
  }

  QueryBuilder<ChatSession, ChatSession, QAfterFilterCondition>
  characterEqualTo(String? value, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        EqualCondition(property: 6, value: value, caseSensitive: caseSensitive),
      );
    });
  }

  QueryBuilder<ChatSession, ChatSession, QAfterFilterCondition>
  characterGreaterThan(String? value, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        GreaterCondition(
          property: 6,
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<ChatSession, ChatSession, QAfterFilterCondition>
  characterGreaterThanOrEqualTo(String? value, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        GreaterOrEqualCondition(
          property: 6,
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<ChatSession, ChatSession, QAfterFilterCondition>
  characterLessThan(String? value, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        LessCondition(property: 6, value: value, caseSensitive: caseSensitive),
      );
    });
  }

  QueryBuilder<ChatSession, ChatSession, QAfterFilterCondition>
  characterLessThanOrEqualTo(String? value, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        LessOrEqualCondition(
          property: 6,
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<ChatSession, ChatSession, QAfterFilterCondition>
  characterBetween(String? lower, String? upper, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        BetweenCondition(
          property: 6,
          lower: lower,
          upper: upper,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<ChatSession, ChatSession, QAfterFilterCondition>
  characterStartsWith(String value, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        StartsWithCondition(
          property: 6,
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<ChatSession, ChatSession, QAfterFilterCondition>
  characterEndsWith(String value, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        EndsWithCondition(
          property: 6,
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<ChatSession, ChatSession, QAfterFilterCondition>
  characterContains(String value, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        ContainsCondition(
          property: 6,
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<ChatSession, ChatSession, QAfterFilterCondition>
  characterMatches(String pattern, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        MatchesCondition(
          property: 6,
          wildcard: pattern,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<ChatSession, ChatSession, QAfterFilterCondition>
  characterIsEmpty() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        const EqualCondition(property: 6, value: ''),
      );
    });
  }

  QueryBuilder<ChatSession, ChatSession, QAfterFilterCondition>
  characterIsNotEmpty() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        const GreaterCondition(property: 6, value: ''),
      );
    });
  }

  QueryBuilder<ChatSession, ChatSession, QAfterFilterCondition>
  lastMsgContentIsNull() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(const IsNullCondition(property: 7));
    });
  }

  QueryBuilder<ChatSession, ChatSession, QAfterFilterCondition>
  lastMsgContentIsNotNull() {
    return QueryBuilder.apply(not(), (query) {
      return query.addFilterCondition(const IsNullCondition(property: 7));
    });
  }

  QueryBuilder<ChatSession, ChatSession, QAfterFilterCondition>
  lastMsgContentEqualTo(String? value, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        EqualCondition(property: 7, value: value, caseSensitive: caseSensitive),
      );
    });
  }

  QueryBuilder<ChatSession, ChatSession, QAfterFilterCondition>
  lastMsgContentGreaterThan(String? value, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        GreaterCondition(
          property: 7,
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<ChatSession, ChatSession, QAfterFilterCondition>
  lastMsgContentGreaterThanOrEqualTo(
    String? value, {
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        GreaterOrEqualCondition(
          property: 7,
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<ChatSession, ChatSession, QAfterFilterCondition>
  lastMsgContentLessThan(String? value, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        LessCondition(property: 7, value: value, caseSensitive: caseSensitive),
      );
    });
  }

  QueryBuilder<ChatSession, ChatSession, QAfterFilterCondition>
  lastMsgContentLessThanOrEqualTo(String? value, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        LessOrEqualCondition(
          property: 7,
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<ChatSession, ChatSession, QAfterFilterCondition>
  lastMsgContentBetween(
    String? lower,
    String? upper, {
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        BetweenCondition(
          property: 7,
          lower: lower,
          upper: upper,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<ChatSession, ChatSession, QAfterFilterCondition>
  lastMsgContentStartsWith(String value, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        StartsWithCondition(
          property: 7,
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<ChatSession, ChatSession, QAfterFilterCondition>
  lastMsgContentEndsWith(String value, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        EndsWithCondition(
          property: 7,
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<ChatSession, ChatSession, QAfterFilterCondition>
  lastMsgContentContains(String value, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        ContainsCondition(
          property: 7,
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<ChatSession, ChatSession, QAfterFilterCondition>
  lastMsgContentMatches(String pattern, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        MatchesCondition(
          property: 7,
          wildcard: pattern,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<ChatSession, ChatSession, QAfterFilterCondition>
  lastMsgContentIsEmpty() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        const EqualCondition(property: 7, value: ''),
      );
    });
  }

  QueryBuilder<ChatSession, ChatSession, QAfterFilterCondition>
  lastMsgContentIsNotEmpty() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        const GreaterCondition(property: 7, value: ''),
      );
    });
  }

  QueryBuilder<ChatSession, ChatSession, QAfterFilterCondition>
  lastMsgTimeIsNull() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(const IsNullCondition(property: 8));
    });
  }

  QueryBuilder<ChatSession, ChatSession, QAfterFilterCondition>
  lastMsgTimeIsNotNull() {
    return QueryBuilder.apply(not(), (query) {
      return query.addFilterCondition(const IsNullCondition(property: 8));
    });
  }

  QueryBuilder<ChatSession, ChatSession, QAfterFilterCondition>
  lastMsgTimeEqualTo(DateTime? value) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        EqualCondition(property: 8, value: value),
      );
    });
  }

  QueryBuilder<ChatSession, ChatSession, QAfterFilterCondition>
  lastMsgTimeGreaterThan(DateTime? value) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        GreaterCondition(property: 8, value: value),
      );
    });
  }

  QueryBuilder<ChatSession, ChatSession, QAfterFilterCondition>
  lastMsgTimeGreaterThanOrEqualTo(DateTime? value) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        GreaterOrEqualCondition(property: 8, value: value),
      );
    });
  }

  QueryBuilder<ChatSession, ChatSession, QAfterFilterCondition>
  lastMsgTimeLessThan(DateTime? value) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(LessCondition(property: 8, value: value));
    });
  }

  QueryBuilder<ChatSession, ChatSession, QAfterFilterCondition>
  lastMsgTimeLessThanOrEqualTo(DateTime? value) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        LessOrEqualCondition(property: 8, value: value),
      );
    });
  }

  QueryBuilder<ChatSession, ChatSession, QAfterFilterCondition>
  lastMsgTimeBetween(DateTime? lower, DateTime? upper) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        BetweenCondition(property: 8, lower: lower, upper: upper),
      );
    });
  }

  QueryBuilder<ChatSession, ChatSession, QAfterFilterCondition>
  catchingIdIsNull() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(const IsNullCondition(property: 9));
    });
  }

  QueryBuilder<ChatSession, ChatSession, QAfterFilterCondition>
  catchingIdIsNotNull() {
    return QueryBuilder.apply(not(), (query) {
      return query.addFilterCondition(const IsNullCondition(property: 9));
    });
  }

  QueryBuilder<ChatSession, ChatSession, QAfterFilterCondition>
  catchingIdEqualTo(int? value) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        EqualCondition(property: 9, value: value),
      );
    });
  }

  QueryBuilder<ChatSession, ChatSession, QAfterFilterCondition>
  catchingIdGreaterThan(int? value) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        GreaterCondition(property: 9, value: value),
      );
    });
  }

  QueryBuilder<ChatSession, ChatSession, QAfterFilterCondition>
  catchingIdGreaterThanOrEqualTo(int? value) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        GreaterOrEqualCondition(property: 9, value: value),
      );
    });
  }

  QueryBuilder<ChatSession, ChatSession, QAfterFilterCondition>
  catchingIdLessThan(int? value) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(LessCondition(property: 9, value: value));
    });
  }

  QueryBuilder<ChatSession, ChatSession, QAfterFilterCondition>
  catchingIdLessThanOrEqualTo(int? value) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        LessOrEqualCondition(property: 9, value: value),
      );
    });
  }

  QueryBuilder<ChatSession, ChatSession, QAfterFilterCondition>
  catchingIdBetween(int? lower, int? upper) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        BetweenCondition(property: 9, lower: lower, upper: upper),
      );
    });
  }

  QueryBuilder<ChatSession, ChatSession, QAfterFilterCondition>
  apiSourceEqualTo(String value, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        EqualCondition(
          property: 10,
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<ChatSession, ChatSession, QAfterFilterCondition>
  apiSourceGreaterThan(String value, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        GreaterCondition(
          property: 10,
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<ChatSession, ChatSession, QAfterFilterCondition>
  apiSourceGreaterThanOrEqualTo(String value, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        GreaterOrEqualCondition(
          property: 10,
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<ChatSession, ChatSession, QAfterFilterCondition>
  apiSourceLessThan(String value, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        LessCondition(property: 10, value: value, caseSensitive: caseSensitive),
      );
    });
  }

  QueryBuilder<ChatSession, ChatSession, QAfterFilterCondition>
  apiSourceLessThanOrEqualTo(String value, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        LessOrEqualCondition(
          property: 10,
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<ChatSession, ChatSession, QAfterFilterCondition>
  apiSourceBetween(String lower, String upper, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        BetweenCondition(
          property: 10,
          lower: lower,
          upper: upper,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<ChatSession, ChatSession, QAfterFilterCondition>
  apiSourceStartsWith(String value, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        StartsWithCondition(
          property: 10,
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<ChatSession, ChatSession, QAfterFilterCondition>
  apiSourceEndsWith(String value, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        EndsWithCondition(
          property: 10,
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<ChatSession, ChatSession, QAfterFilterCondition>
  apiSourceContains(String value, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        ContainsCondition(
          property: 10,
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<ChatSession, ChatSession, QAfterFilterCondition>
  apiSourceMatches(String pattern, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        MatchesCondition(
          property: 10,
          wildcard: pattern,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<ChatSession, ChatSession, QAfterFilterCondition>
  apiSourceIsEmpty() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        const EqualCondition(property: 10, value: ''),
      );
    });
  }

  QueryBuilder<ChatSession, ChatSession, QAfterFilterCondition>
  apiSourceIsNotEmpty() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        const GreaterCondition(property: 10, value: ''),
      );
    });
  }

  QueryBuilder<ChatSession, ChatSession, QAfterFilterCondition>
  temperatureEqualTo(double value, {double epsilon = Filter.epsilon}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        EqualCondition(property: 11, value: value, epsilon: epsilon),
      );
    });
  }

  QueryBuilder<ChatSession, ChatSession, QAfterFilterCondition>
  temperatureGreaterThan(double value, {double epsilon = Filter.epsilon}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        GreaterCondition(property: 11, value: value, epsilon: epsilon),
      );
    });
  }

  QueryBuilder<ChatSession, ChatSession, QAfterFilterCondition>
  temperatureGreaterThanOrEqualTo(
    double value, {
    double epsilon = Filter.epsilon,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        GreaterOrEqualCondition(property: 11, value: value, epsilon: epsilon),
      );
    });
  }

  QueryBuilder<ChatSession, ChatSession, QAfterFilterCondition>
  temperatureLessThan(double value, {double epsilon = Filter.epsilon}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        LessCondition(property: 11, value: value, epsilon: epsilon),
      );
    });
  }

  QueryBuilder<ChatSession, ChatSession, QAfterFilterCondition>
  temperatureLessThanOrEqualTo(
    double value, {
    double epsilon = Filter.epsilon,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        LessOrEqualCondition(property: 11, value: value, epsilon: epsilon),
      );
    });
  }

  QueryBuilder<ChatSession, ChatSession, QAfterFilterCondition>
  temperatureBetween(
    double lower,
    double upper, {
    double epsilon = Filter.epsilon,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        BetweenCondition(
          property: 11,
          lower: lower,
          upper: upper,

          epsilon: epsilon,
        ),
      );
    });
  }

  QueryBuilder<ChatSession, ChatSession, QAfterFilterCondition>
  maxContextLengthEqualTo(int value) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        EqualCondition(property: 12, value: value),
      );
    });
  }

  QueryBuilder<ChatSession, ChatSession, QAfterFilterCondition>
  maxContextLengthGreaterThan(int value) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        GreaterCondition(property: 12, value: value),
      );
    });
  }

  QueryBuilder<ChatSession, ChatSession, QAfterFilterCondition>
  maxContextLengthGreaterThanOrEqualTo(int value) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        GreaterOrEqualCondition(property: 12, value: value),
      );
    });
  }

  QueryBuilder<ChatSession, ChatSession, QAfterFilterCondition>
  maxContextLengthLessThan(int value) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        LessCondition(property: 12, value: value),
      );
    });
  }

  QueryBuilder<ChatSession, ChatSession, QAfterFilterCondition>
  maxContextLengthLessThanOrEqualTo(int value) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        LessOrEqualCondition(property: 12, value: value),
      );
    });
  }

  QueryBuilder<ChatSession, ChatSession, QAfterFilterCondition>
  maxContextLengthBetween(int lower, int upper) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        BetweenCondition(property: 12, lower: lower, upper: upper),
      );
    });
  }

  QueryBuilder<ChatSession, ChatSession, QAfterFilterCondition> topPEqualTo(
    double value, {
    double epsilon = Filter.epsilon,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        EqualCondition(property: 13, value: value, epsilon: epsilon),
      );
    });
  }

  QueryBuilder<ChatSession, ChatSession, QAfterFilterCondition> topPGreaterThan(
    double value, {
    double epsilon = Filter.epsilon,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        GreaterCondition(property: 13, value: value, epsilon: epsilon),
      );
    });
  }

  QueryBuilder<ChatSession, ChatSession, QAfterFilterCondition>
  topPGreaterThanOrEqualTo(double value, {double epsilon = Filter.epsilon}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        GreaterOrEqualCondition(property: 13, value: value, epsilon: epsilon),
      );
    });
  }

  QueryBuilder<ChatSession, ChatSession, QAfterFilterCondition> topPLessThan(
    double value, {
    double epsilon = Filter.epsilon,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        LessCondition(property: 13, value: value, epsilon: epsilon),
      );
    });
  }

  QueryBuilder<ChatSession, ChatSession, QAfterFilterCondition>
  topPLessThanOrEqualTo(double value, {double epsilon = Filter.epsilon}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        LessOrEqualCondition(property: 13, value: value, epsilon: epsilon),
      );
    });
  }

  QueryBuilder<ChatSession, ChatSession, QAfterFilterCondition> topPBetween(
    double lower,
    double upper, {
    double epsilon = Filter.epsilon,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        BetweenCondition(
          property: 13,
          lower: lower,
          upper: upper,

          epsilon: epsilon,
        ),
      );
    });
  }

  QueryBuilder<ChatSession, ChatSession, QAfterFilterCondition>
  frequencyPenaltyEqualTo(double value, {double epsilon = Filter.epsilon}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        EqualCondition(property: 14, value: value, epsilon: epsilon),
      );
    });
  }

  QueryBuilder<ChatSession, ChatSession, QAfterFilterCondition>
  frequencyPenaltyGreaterThan(double value, {double epsilon = Filter.epsilon}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        GreaterCondition(property: 14, value: value, epsilon: epsilon),
      );
    });
  }

  QueryBuilder<ChatSession, ChatSession, QAfterFilterCondition>
  frequencyPenaltyGreaterThanOrEqualTo(
    double value, {
    double epsilon = Filter.epsilon,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        GreaterOrEqualCondition(property: 14, value: value, epsilon: epsilon),
      );
    });
  }

  QueryBuilder<ChatSession, ChatSession, QAfterFilterCondition>
  frequencyPenaltyLessThan(double value, {double epsilon = Filter.epsilon}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        LessCondition(property: 14, value: value, epsilon: epsilon),
      );
    });
  }

  QueryBuilder<ChatSession, ChatSession, QAfterFilterCondition>
  frequencyPenaltyLessThanOrEqualTo(
    double value, {
    double epsilon = Filter.epsilon,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        LessOrEqualCondition(property: 14, value: value, epsilon: epsilon),
      );
    });
  }

  QueryBuilder<ChatSession, ChatSession, QAfterFilterCondition>
  frequencyPenaltyBetween(
    double lower,
    double upper, {
    double epsilon = Filter.epsilon,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        BetweenCondition(
          property: 14,
          lower: lower,
          upper: upper,

          epsilon: epsilon,
        ),
      );
    });
  }

  QueryBuilder<ChatSession, ChatSession, QAfterFilterCondition>
  presencePenaltyEqualTo(double value, {double epsilon = Filter.epsilon}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        EqualCondition(property: 15, value: value, epsilon: epsilon),
      );
    });
  }

  QueryBuilder<ChatSession, ChatSession, QAfterFilterCondition>
  presencePenaltyGreaterThan(double value, {double epsilon = Filter.epsilon}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        GreaterCondition(property: 15, value: value, epsilon: epsilon),
      );
    });
  }

  QueryBuilder<ChatSession, ChatSession, QAfterFilterCondition>
  presencePenaltyGreaterThanOrEqualTo(
    double value, {
    double epsilon = Filter.epsilon,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        GreaterOrEqualCondition(property: 15, value: value, epsilon: epsilon),
      );
    });
  }

  QueryBuilder<ChatSession, ChatSession, QAfterFilterCondition>
  presencePenaltyLessThan(double value, {double epsilon = Filter.epsilon}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        LessCondition(property: 15, value: value, epsilon: epsilon),
      );
    });
  }

  QueryBuilder<ChatSession, ChatSession, QAfterFilterCondition>
  presencePenaltyLessThanOrEqualTo(
    double value, {
    double epsilon = Filter.epsilon,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        LessOrEqualCondition(property: 15, value: value, epsilon: epsilon),
      );
    });
  }

  QueryBuilder<ChatSession, ChatSession, QAfterFilterCondition>
  presencePenaltyBetween(
    double lower,
    double upper, {
    double epsilon = Filter.epsilon,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        BetweenCondition(
          property: 15,
          lower: lower,
          upper: upper,

          epsilon: epsilon,
        ),
      );
    });
  }

  QueryBuilder<ChatSession, ChatSession, QAfterFilterCondition>
  streamResponseEqualTo(bool value) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        EqualCondition(property: 16, value: value),
      );
    });
  }

  QueryBuilder<ChatSession, ChatSession, QAfterFilterCondition>
  maxTokensEqualTo(int value) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        EqualCondition(property: 17, value: value),
      );
    });
  }

  QueryBuilder<ChatSession, ChatSession, QAfterFilterCondition>
  maxTokensGreaterThan(int value) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        GreaterCondition(property: 17, value: value),
      );
    });
  }

  QueryBuilder<ChatSession, ChatSession, QAfterFilterCondition>
  maxTokensGreaterThanOrEqualTo(int value) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        GreaterOrEqualCondition(property: 17, value: value),
      );
    });
  }

  QueryBuilder<ChatSession, ChatSession, QAfterFilterCondition>
  maxTokensLessThan(int value) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        LessCondition(property: 17, value: value),
      );
    });
  }

  QueryBuilder<ChatSession, ChatSession, QAfterFilterCondition>
  maxTokensLessThanOrEqualTo(int value) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        LessOrEqualCondition(property: 17, value: value),
      );
    });
  }

  QueryBuilder<ChatSession, ChatSession, QAfterFilterCondition>
  maxTokensBetween(int lower, int upper) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        BetweenCondition(property: 17, lower: lower, upper: upper),
      );
    });
  }

  QueryBuilder<ChatSession, ChatSession, QAfterFilterCondition>
  includeThinkingEqualTo(bool value) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        EqualCondition(property: 18, value: value),
      );
    });
  }
}

extension ChatSessionQueryObject
    on QueryBuilder<ChatSession, ChatSession, QFilterCondition> {}

extension ChatSessionQuerySortBy
    on QueryBuilder<ChatSession, ChatSession, QSortBy> {
  QueryBuilder<ChatSession, ChatSession, QAfterSortBy> sortById() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(0);
    });
  }

  QueryBuilder<ChatSession, ChatSession, QAfterSortBy> sortByIdDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(0, sort: Sort.desc);
    });
  }

  QueryBuilder<ChatSession, ChatSession, QAfterSortBy> sortByTitle({
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(1, caseSensitive: caseSensitive);
    });
  }

  QueryBuilder<ChatSession, ChatSession, QAfterSortBy> sortByTitleDesc({
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(1, sort: Sort.desc, caseSensitive: caseSensitive);
    });
  }

  QueryBuilder<ChatSession, ChatSession, QAfterSortBy> sortBySystemPrompt({
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(3, caseSensitive: caseSensitive);
    });
  }

  QueryBuilder<ChatSession, ChatSession, QAfterSortBy> sortBySystemPromptDesc({
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(3, sort: Sort.desc, caseSensitive: caseSensitive);
    });
  }

  QueryBuilder<ChatSession, ChatSession, QAfterSortBy> sortByEnabledTools() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(4);
    });
  }

  QueryBuilder<ChatSession, ChatSession, QAfterSortBy>
  sortByEnabledToolsDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(4, sort: Sort.desc);
    });
  }

  QueryBuilder<ChatSession, ChatSession, QAfterSortBy>
  sortByIsCharacterSession() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(5);
    });
  }

  QueryBuilder<ChatSession, ChatSession, QAfterSortBy>
  sortByIsCharacterSessionDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(5, sort: Sort.desc);
    });
  }

  QueryBuilder<ChatSession, ChatSession, QAfterSortBy> sortByCharacter({
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(6, caseSensitive: caseSensitive);
    });
  }

  QueryBuilder<ChatSession, ChatSession, QAfterSortBy> sortByCharacterDesc({
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(6, sort: Sort.desc, caseSensitive: caseSensitive);
    });
  }

  QueryBuilder<ChatSession, ChatSession, QAfterSortBy> sortByLastMsgContent({
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(7, caseSensitive: caseSensitive);
    });
  }

  QueryBuilder<ChatSession, ChatSession, QAfterSortBy>
  sortByLastMsgContentDesc({bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(7, sort: Sort.desc, caseSensitive: caseSensitive);
    });
  }

  QueryBuilder<ChatSession, ChatSession, QAfterSortBy> sortByLastMsgTime() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(8);
    });
  }

  QueryBuilder<ChatSession, ChatSession, QAfterSortBy> sortByLastMsgTimeDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(8, sort: Sort.desc);
    });
  }

  QueryBuilder<ChatSession, ChatSession, QAfterSortBy> sortByCatchingId() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(9);
    });
  }

  QueryBuilder<ChatSession, ChatSession, QAfterSortBy> sortByCatchingIdDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(9, sort: Sort.desc);
    });
  }

  QueryBuilder<ChatSession, ChatSession, QAfterSortBy> sortByApiSource({
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(10, caseSensitive: caseSensitive);
    });
  }

  QueryBuilder<ChatSession, ChatSession, QAfterSortBy> sortByApiSourceDesc({
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(10, sort: Sort.desc, caseSensitive: caseSensitive);
    });
  }

  QueryBuilder<ChatSession, ChatSession, QAfterSortBy> sortByTemperature() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(11);
    });
  }

  QueryBuilder<ChatSession, ChatSession, QAfterSortBy> sortByTemperatureDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(11, sort: Sort.desc);
    });
  }

  QueryBuilder<ChatSession, ChatSession, QAfterSortBy>
  sortByMaxContextLength() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(12);
    });
  }

  QueryBuilder<ChatSession, ChatSession, QAfterSortBy>
  sortByMaxContextLengthDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(12, sort: Sort.desc);
    });
  }

  QueryBuilder<ChatSession, ChatSession, QAfterSortBy> sortByTopP() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(13);
    });
  }

  QueryBuilder<ChatSession, ChatSession, QAfterSortBy> sortByTopPDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(13, sort: Sort.desc);
    });
  }

  QueryBuilder<ChatSession, ChatSession, QAfterSortBy>
  sortByFrequencyPenalty() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(14);
    });
  }

  QueryBuilder<ChatSession, ChatSession, QAfterSortBy>
  sortByFrequencyPenaltyDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(14, sort: Sort.desc);
    });
  }

  QueryBuilder<ChatSession, ChatSession, QAfterSortBy> sortByPresencePenalty() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(15);
    });
  }

  QueryBuilder<ChatSession, ChatSession, QAfterSortBy>
  sortByPresencePenaltyDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(15, sort: Sort.desc);
    });
  }

  QueryBuilder<ChatSession, ChatSession, QAfterSortBy> sortByStreamResponse() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(16);
    });
  }

  QueryBuilder<ChatSession, ChatSession, QAfterSortBy>
  sortByStreamResponseDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(16, sort: Sort.desc);
    });
  }

  QueryBuilder<ChatSession, ChatSession, QAfterSortBy> sortByMaxTokens() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(17);
    });
  }

  QueryBuilder<ChatSession, ChatSession, QAfterSortBy> sortByMaxTokensDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(17, sort: Sort.desc);
    });
  }

  QueryBuilder<ChatSession, ChatSession, QAfterSortBy> sortByIncludeThinking() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(18);
    });
  }

  QueryBuilder<ChatSession, ChatSession, QAfterSortBy>
  sortByIncludeThinkingDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(18, sort: Sort.desc);
    });
  }
}

extension ChatSessionQuerySortThenBy
    on QueryBuilder<ChatSession, ChatSession, QSortThenBy> {
  QueryBuilder<ChatSession, ChatSession, QAfterSortBy> thenById() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(0);
    });
  }

  QueryBuilder<ChatSession, ChatSession, QAfterSortBy> thenByIdDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(0, sort: Sort.desc);
    });
  }

  QueryBuilder<ChatSession, ChatSession, QAfterSortBy> thenByTitle({
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(1, caseSensitive: caseSensitive);
    });
  }

  QueryBuilder<ChatSession, ChatSession, QAfterSortBy> thenByTitleDesc({
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(1, sort: Sort.desc, caseSensitive: caseSensitive);
    });
  }

  QueryBuilder<ChatSession, ChatSession, QAfterSortBy> thenBySystemPrompt({
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(3, caseSensitive: caseSensitive);
    });
  }

  QueryBuilder<ChatSession, ChatSession, QAfterSortBy> thenBySystemPromptDesc({
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(3, sort: Sort.desc, caseSensitive: caseSensitive);
    });
  }

  QueryBuilder<ChatSession, ChatSession, QAfterSortBy> thenByEnabledTools() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(4);
    });
  }

  QueryBuilder<ChatSession, ChatSession, QAfterSortBy>
  thenByEnabledToolsDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(4, sort: Sort.desc);
    });
  }

  QueryBuilder<ChatSession, ChatSession, QAfterSortBy>
  thenByIsCharacterSession() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(5);
    });
  }

  QueryBuilder<ChatSession, ChatSession, QAfterSortBy>
  thenByIsCharacterSessionDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(5, sort: Sort.desc);
    });
  }

  QueryBuilder<ChatSession, ChatSession, QAfterSortBy> thenByCharacter({
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(6, caseSensitive: caseSensitive);
    });
  }

  QueryBuilder<ChatSession, ChatSession, QAfterSortBy> thenByCharacterDesc({
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(6, sort: Sort.desc, caseSensitive: caseSensitive);
    });
  }

  QueryBuilder<ChatSession, ChatSession, QAfterSortBy> thenByLastMsgContent({
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(7, caseSensitive: caseSensitive);
    });
  }

  QueryBuilder<ChatSession, ChatSession, QAfterSortBy>
  thenByLastMsgContentDesc({bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(7, sort: Sort.desc, caseSensitive: caseSensitive);
    });
  }

  QueryBuilder<ChatSession, ChatSession, QAfterSortBy> thenByLastMsgTime() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(8);
    });
  }

  QueryBuilder<ChatSession, ChatSession, QAfterSortBy> thenByLastMsgTimeDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(8, sort: Sort.desc);
    });
  }

  QueryBuilder<ChatSession, ChatSession, QAfterSortBy> thenByCatchingId() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(9);
    });
  }

  QueryBuilder<ChatSession, ChatSession, QAfterSortBy> thenByCatchingIdDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(9, sort: Sort.desc);
    });
  }

  QueryBuilder<ChatSession, ChatSession, QAfterSortBy> thenByApiSource({
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(10, caseSensitive: caseSensitive);
    });
  }

  QueryBuilder<ChatSession, ChatSession, QAfterSortBy> thenByApiSourceDesc({
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(10, sort: Sort.desc, caseSensitive: caseSensitive);
    });
  }

  QueryBuilder<ChatSession, ChatSession, QAfterSortBy> thenByTemperature() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(11);
    });
  }

  QueryBuilder<ChatSession, ChatSession, QAfterSortBy> thenByTemperatureDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(11, sort: Sort.desc);
    });
  }

  QueryBuilder<ChatSession, ChatSession, QAfterSortBy>
  thenByMaxContextLength() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(12);
    });
  }

  QueryBuilder<ChatSession, ChatSession, QAfterSortBy>
  thenByMaxContextLengthDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(12, sort: Sort.desc);
    });
  }

  QueryBuilder<ChatSession, ChatSession, QAfterSortBy> thenByTopP() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(13);
    });
  }

  QueryBuilder<ChatSession, ChatSession, QAfterSortBy> thenByTopPDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(13, sort: Sort.desc);
    });
  }

  QueryBuilder<ChatSession, ChatSession, QAfterSortBy>
  thenByFrequencyPenalty() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(14);
    });
  }

  QueryBuilder<ChatSession, ChatSession, QAfterSortBy>
  thenByFrequencyPenaltyDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(14, sort: Sort.desc);
    });
  }

  QueryBuilder<ChatSession, ChatSession, QAfterSortBy> thenByPresencePenalty() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(15);
    });
  }

  QueryBuilder<ChatSession, ChatSession, QAfterSortBy>
  thenByPresencePenaltyDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(15, sort: Sort.desc);
    });
  }

  QueryBuilder<ChatSession, ChatSession, QAfterSortBy> thenByStreamResponse() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(16);
    });
  }

  QueryBuilder<ChatSession, ChatSession, QAfterSortBy>
  thenByStreamResponseDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(16, sort: Sort.desc);
    });
  }

  QueryBuilder<ChatSession, ChatSession, QAfterSortBy> thenByMaxTokens() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(17);
    });
  }

  QueryBuilder<ChatSession, ChatSession, QAfterSortBy> thenByMaxTokensDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(17, sort: Sort.desc);
    });
  }

  QueryBuilder<ChatSession, ChatSession, QAfterSortBy> thenByIncludeThinking() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(18);
    });
  }

  QueryBuilder<ChatSession, ChatSession, QAfterSortBy>
  thenByIncludeThinkingDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(18, sort: Sort.desc);
    });
  }
}

extension ChatSessionQueryWhereDistinct
    on QueryBuilder<ChatSession, ChatSession, QDistinct> {
  QueryBuilder<ChatSession, ChatSession, QAfterDistinct> distinctByTitle({
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addDistinctBy(1, caseSensitive: caseSensitive);
    });
  }

  QueryBuilder<ChatSession, ChatSession, QAfterDistinct> distinctByMessages() {
    return QueryBuilder.apply(this, (query) {
      return query.addDistinctBy(2);
    });
  }

  QueryBuilder<ChatSession, ChatSession, QAfterDistinct>
  distinctBySystemPrompt({bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addDistinctBy(3, caseSensitive: caseSensitive);
    });
  }

  QueryBuilder<ChatSession, ChatSession, QAfterDistinct>
  distinctByEnabledTools() {
    return QueryBuilder.apply(this, (query) {
      return query.addDistinctBy(4);
    });
  }

  QueryBuilder<ChatSession, ChatSession, QAfterDistinct>
  distinctByIsCharacterSession() {
    return QueryBuilder.apply(this, (query) {
      return query.addDistinctBy(5);
    });
  }

  QueryBuilder<ChatSession, ChatSession, QAfterDistinct> distinctByCharacter({
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addDistinctBy(6, caseSensitive: caseSensitive);
    });
  }

  QueryBuilder<ChatSession, ChatSession, QAfterDistinct>
  distinctByLastMsgContent({bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addDistinctBy(7, caseSensitive: caseSensitive);
    });
  }

  QueryBuilder<ChatSession, ChatSession, QAfterDistinct>
  distinctByLastMsgTime() {
    return QueryBuilder.apply(this, (query) {
      return query.addDistinctBy(8);
    });
  }

  QueryBuilder<ChatSession, ChatSession, QAfterDistinct>
  distinctByCatchingId() {
    return QueryBuilder.apply(this, (query) {
      return query.addDistinctBy(9);
    });
  }

  QueryBuilder<ChatSession, ChatSession, QAfterDistinct> distinctByApiSource({
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addDistinctBy(10, caseSensitive: caseSensitive);
    });
  }

  QueryBuilder<ChatSession, ChatSession, QAfterDistinct>
  distinctByTemperature() {
    return QueryBuilder.apply(this, (query) {
      return query.addDistinctBy(11);
    });
  }

  QueryBuilder<ChatSession, ChatSession, QAfterDistinct>
  distinctByMaxContextLength() {
    return QueryBuilder.apply(this, (query) {
      return query.addDistinctBy(12);
    });
  }

  QueryBuilder<ChatSession, ChatSession, QAfterDistinct> distinctByTopP() {
    return QueryBuilder.apply(this, (query) {
      return query.addDistinctBy(13);
    });
  }

  QueryBuilder<ChatSession, ChatSession, QAfterDistinct>
  distinctByFrequencyPenalty() {
    return QueryBuilder.apply(this, (query) {
      return query.addDistinctBy(14);
    });
  }

  QueryBuilder<ChatSession, ChatSession, QAfterDistinct>
  distinctByPresencePenalty() {
    return QueryBuilder.apply(this, (query) {
      return query.addDistinctBy(15);
    });
  }

  QueryBuilder<ChatSession, ChatSession, QAfterDistinct>
  distinctByStreamResponse() {
    return QueryBuilder.apply(this, (query) {
      return query.addDistinctBy(16);
    });
  }

  QueryBuilder<ChatSession, ChatSession, QAfterDistinct> distinctByMaxTokens() {
    return QueryBuilder.apply(this, (query) {
      return query.addDistinctBy(17);
    });
  }

  QueryBuilder<ChatSession, ChatSession, QAfterDistinct>
  distinctByIncludeThinking() {
    return QueryBuilder.apply(this, (query) {
      return query.addDistinctBy(18);
    });
  }
}

extension ChatSessionQueryProperty1
    on QueryBuilder<ChatSession, ChatSession, QProperty> {
  QueryBuilder<ChatSession, int, QAfterProperty> idProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addProperty(0);
    });
  }

  QueryBuilder<ChatSession, String, QAfterProperty> titleProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addProperty(1);
    });
  }

  QueryBuilder<ChatSession, List<int>, QAfterProperty> messagesProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addProperty(2);
    });
  }

  QueryBuilder<ChatSession, String, QAfterProperty> systemPromptProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addProperty(3);
    });
  }

  QueryBuilder<ChatSession, bool, QAfterProperty> enabledToolsProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addProperty(4);
    });
  }

  QueryBuilder<ChatSession, bool, QAfterProperty> isCharacterSessionProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addProperty(5);
    });
  }

  QueryBuilder<ChatSession, String?, QAfterProperty> characterProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addProperty(6);
    });
  }

  QueryBuilder<ChatSession, String?, QAfterProperty> lastMsgContentProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addProperty(7);
    });
  }

  QueryBuilder<ChatSession, DateTime?, QAfterProperty> lastMsgTimeProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addProperty(8);
    });
  }

  QueryBuilder<ChatSession, int?, QAfterProperty> catchingIdProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addProperty(9);
    });
  }

  QueryBuilder<ChatSession, String, QAfterProperty> apiSourceProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addProperty(10);
    });
  }

  QueryBuilder<ChatSession, double, QAfterProperty> temperatureProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addProperty(11);
    });
  }

  QueryBuilder<ChatSession, int, QAfterProperty> maxContextLengthProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addProperty(12);
    });
  }

  QueryBuilder<ChatSession, double, QAfterProperty> topPProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addProperty(13);
    });
  }

  QueryBuilder<ChatSession, double, QAfterProperty> frequencyPenaltyProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addProperty(14);
    });
  }

  QueryBuilder<ChatSession, double, QAfterProperty> presencePenaltyProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addProperty(15);
    });
  }

  QueryBuilder<ChatSession, bool, QAfterProperty> streamResponseProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addProperty(16);
    });
  }

  QueryBuilder<ChatSession, int, QAfterProperty> maxTokensProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addProperty(17);
    });
  }

  QueryBuilder<ChatSession, bool, QAfterProperty> includeThinkingProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addProperty(18);
    });
  }
}

extension ChatSessionQueryProperty2<R>
    on QueryBuilder<ChatSession, R, QAfterProperty> {
  QueryBuilder<ChatSession, (R, int), QAfterProperty> idProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addProperty(0);
    });
  }

  QueryBuilder<ChatSession, (R, String), QAfterProperty> titleProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addProperty(1);
    });
  }

  QueryBuilder<ChatSession, (R, List<int>), QAfterProperty> messagesProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addProperty(2);
    });
  }

  QueryBuilder<ChatSession, (R, String), QAfterProperty>
  systemPromptProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addProperty(3);
    });
  }

  QueryBuilder<ChatSession, (R, bool), QAfterProperty> enabledToolsProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addProperty(4);
    });
  }

  QueryBuilder<ChatSession, (R, bool), QAfterProperty>
  isCharacterSessionProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addProperty(5);
    });
  }

  QueryBuilder<ChatSession, (R, String?), QAfterProperty> characterProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addProperty(6);
    });
  }

  QueryBuilder<ChatSession, (R, String?), QAfterProperty>
  lastMsgContentProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addProperty(7);
    });
  }

  QueryBuilder<ChatSession, (R, DateTime?), QAfterProperty>
  lastMsgTimeProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addProperty(8);
    });
  }

  QueryBuilder<ChatSession, (R, int?), QAfterProperty> catchingIdProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addProperty(9);
    });
  }

  QueryBuilder<ChatSession, (R, String), QAfterProperty> apiSourceProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addProperty(10);
    });
  }

  QueryBuilder<ChatSession, (R, double), QAfterProperty> temperatureProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addProperty(11);
    });
  }

  QueryBuilder<ChatSession, (R, int), QAfterProperty>
  maxContextLengthProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addProperty(12);
    });
  }

  QueryBuilder<ChatSession, (R, double), QAfterProperty> topPProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addProperty(13);
    });
  }

  QueryBuilder<ChatSession, (R, double), QAfterProperty>
  frequencyPenaltyProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addProperty(14);
    });
  }

  QueryBuilder<ChatSession, (R, double), QAfterProperty>
  presencePenaltyProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addProperty(15);
    });
  }

  QueryBuilder<ChatSession, (R, bool), QAfterProperty>
  streamResponseProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addProperty(16);
    });
  }

  QueryBuilder<ChatSession, (R, int), QAfterProperty> maxTokensProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addProperty(17);
    });
  }

  QueryBuilder<ChatSession, (R, bool), QAfterProperty>
  includeThinkingProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addProperty(18);
    });
  }
}

extension ChatSessionQueryProperty3<R1, R2>
    on QueryBuilder<ChatSession, (R1, R2), QAfterProperty> {
  QueryBuilder<ChatSession, (R1, R2, int), QOperations> idProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addProperty(0);
    });
  }

  QueryBuilder<ChatSession, (R1, R2, String), QOperations> titleProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addProperty(1);
    });
  }

  QueryBuilder<ChatSession, (R1, R2, List<int>), QOperations>
  messagesProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addProperty(2);
    });
  }

  QueryBuilder<ChatSession, (R1, R2, String), QOperations>
  systemPromptProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addProperty(3);
    });
  }

  QueryBuilder<ChatSession, (R1, R2, bool), QOperations>
  enabledToolsProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addProperty(4);
    });
  }

  QueryBuilder<ChatSession, (R1, R2, bool), QOperations>
  isCharacterSessionProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addProperty(5);
    });
  }

  QueryBuilder<ChatSession, (R1, R2, String?), QOperations>
  characterProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addProperty(6);
    });
  }

  QueryBuilder<ChatSession, (R1, R2, String?), QOperations>
  lastMsgContentProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addProperty(7);
    });
  }

  QueryBuilder<ChatSession, (R1, R2, DateTime?), QOperations>
  lastMsgTimeProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addProperty(8);
    });
  }

  QueryBuilder<ChatSession, (R1, R2, int?), QOperations> catchingIdProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addProperty(9);
    });
  }

  QueryBuilder<ChatSession, (R1, R2, String), QOperations> apiSourceProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addProperty(10);
    });
  }

  QueryBuilder<ChatSession, (R1, R2, double), QOperations>
  temperatureProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addProperty(11);
    });
  }

  QueryBuilder<ChatSession, (R1, R2, int), QOperations>
  maxContextLengthProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addProperty(12);
    });
  }

  QueryBuilder<ChatSession, (R1, R2, double), QOperations> topPProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addProperty(13);
    });
  }

  QueryBuilder<ChatSession, (R1, R2, double), QOperations>
  frequencyPenaltyProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addProperty(14);
    });
  }

  QueryBuilder<ChatSession, (R1, R2, double), QOperations>
  presencePenaltyProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addProperty(15);
    });
  }

  QueryBuilder<ChatSession, (R1, R2, bool), QOperations>
  streamResponseProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addProperty(16);
    });
  }

  QueryBuilder<ChatSession, (R1, R2, int), QOperations> maxTokensProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addProperty(17);
    });
  }

  QueryBuilder<ChatSession, (R1, R2, bool), QOperations>
  includeThinkingProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addProperty(18);
    });
  }
}
