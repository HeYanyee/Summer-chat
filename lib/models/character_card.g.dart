// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'character_card.dart';

// **************************************************************************
// _IsarCollectionGenerator
// **************************************************************************

// coverage:ignore-file
// ignore_for_file: duplicate_ignore, invalid_use_of_protected_member, lines_longer_than_80_chars, constant_identifier_names, avoid_js_rounded_ints, no_leading_underscores_for_local_identifiers, require_trailing_commas, unnecessary_parenthesis, unnecessary_raw_strings, unnecessary_null_in_if_null_operators, library_private_types_in_public_api, prefer_const_constructors
// ignore_for_file: type=lint

extension GetCharacterCardCollection on Isar {
  IsarCollection<int, CharacterCard> get characterCards => this.collection();
}

final CharacterCardSchema = IsarGeneratedSchema(
  schema: IsarSchema(
    name: 'CharacterCard',
    idName: 'id',
    embedded: false,
    properties: [
      IsarPropertySchema(name: 'name', type: IsarType.string),
      IsarPropertySchema(name: 'description', type: IsarType.string),
      IsarPropertySchema(name: 'longMemory', type: IsarType.string),
      IsarPropertySchema(name: 'shortMemory', type: IsarType.string),
      IsarPropertySchema(name: 'longMemoryHistory', type: IsarType.stringList),
      IsarPropertySchema(name: 'shortMemoryHistory', type: IsarType.stringList),
      IsarPropertySchema(name: 'avatar', type: IsarType.string),
      IsarPropertySchema(name: 'shortDescription', type: IsarType.string),
      IsarPropertySchema(name: 'refreshCount', type: IsarType.long),
      IsarPropertySchema(name: 'lastRefreshTime', type: IsarType.dateTime),
      IsarPropertySchema(name: 'refreshThreshold', type: IsarType.long),
      IsarPropertySchema(name: 'hideReasoningBubbles', type: IsarType.bool),
      IsarPropertySchema(name: 'autoReadReply', type: IsarType.bool),
      IsarPropertySchema(name: 'session', type: IsarType.long),
    ],
    indexes: [
      IsarIndexSchema(
        name: 'name',
        properties: ["name"],
        unique: false,
        hash: false,
      ),
    ],
  ),
  converter: IsarObjectConverter<int, CharacterCard>(
    serialize: serializeCharacterCard,
    deserialize: deserializeCharacterCard,
    deserializeProperty: deserializeCharacterCardProp,
  ),
  getEmbeddedSchemas: () => [],
);

@isarProtected
int serializeCharacterCard(IsarWriter writer, CharacterCard object) {
  IsarCore.writeString(writer, 1, object.name);
  IsarCore.writeString(writer, 2, object.description);
  IsarCore.writeString(writer, 3, object.longMemory);
  IsarCore.writeString(writer, 4, object.shortMemory);
  {
    final list = object.longMemoryHistory;
    final listWriter = IsarCore.beginList(writer, 5, list.length);
    for (var i = 0; i < list.length; i++) {
      IsarCore.writeString(listWriter, i, list[i]);
    }
    IsarCore.endList(writer, listWriter);
  }
  {
    final list = object.shortMemoryHistory;
    final listWriter = IsarCore.beginList(writer, 6, list.length);
    for (var i = 0; i < list.length; i++) {
      IsarCore.writeString(listWriter, i, list[i]);
    }
    IsarCore.endList(writer, listWriter);
  }
  {
    final value = object.avatar;
    if (value == null) {
      IsarCore.writeNull(writer, 7);
    } else {
      IsarCore.writeString(writer, 7, value);
    }
  }
  {
    final value = object.shortDescription;
    if (value == null) {
      IsarCore.writeNull(writer, 8);
    } else {
      IsarCore.writeString(writer, 8, value);
    }
  }
  IsarCore.writeLong(writer, 9, object.refreshCount ?? -9223372036854775808);
  IsarCore.writeLong(
    writer,
    10,
    object.lastRefreshTime?.toUtc().microsecondsSinceEpoch ??
        -9223372036854775808,
  );
  IsarCore.writeLong(
    writer,
    11,
    object.refreshThreshold ?? -9223372036854775808,
  );
  {
    final value = object.hideReasoningBubbles;
    if (value == null) {
      IsarCore.writeNull(writer, 12);
    } else {
      IsarCore.writeBool(writer, 12, value: value);
    }
  }
  {
    final value = object.autoReadReply;
    if (value == null) {
      IsarCore.writeNull(writer, 13);
    } else {
      IsarCore.writeBool(writer, 13, value: value);
    }
  }
  IsarCore.writeLong(writer, 14, object.session);
  return object.id;
}

@isarProtected
CharacterCard deserializeCharacterCard(IsarReader reader) {
  final int _id;
  _id = IsarCore.readId(reader);
  final object = CharacterCard(_id);
  object.name = IsarCore.readString(reader, 1) ?? '';
  object.description = IsarCore.readString(reader, 2) ?? '';
  object.longMemory = IsarCore.readString(reader, 3) ?? '';
  object.shortMemory = IsarCore.readString(reader, 4) ?? '';
  {
    final length = IsarCore.readList(reader, 5, IsarCore.readerPtrPtr);
    {
      final reader = IsarCore.readerPtr;
      if (reader.isNull) {
        object.longMemoryHistory = const <String>[];
      } else {
        final list = List<String>.filled(length, '', growable: true);
        for (var i = 0; i < length; i++) {
          list[i] = IsarCore.readString(reader, i) ?? '';
        }
        IsarCore.freeReader(reader);
        object.longMemoryHistory = list;
      }
    }
  }
  {
    final length = IsarCore.readList(reader, 6, IsarCore.readerPtrPtr);
    {
      final reader = IsarCore.readerPtr;
      if (reader.isNull) {
        object.shortMemoryHistory = const <String>[];
      } else {
        final list = List<String>.filled(length, '', growable: true);
        for (var i = 0; i < length; i++) {
          list[i] = IsarCore.readString(reader, i) ?? '';
        }
        IsarCore.freeReader(reader);
        object.shortMemoryHistory = list;
      }
    }
  }
  object.avatar = IsarCore.readString(reader, 7);
  object.shortDescription = IsarCore.readString(reader, 8);
  {
    final value = IsarCore.readLong(reader, 9);
    if (value == -9223372036854775808) {
      object.refreshCount = null;
    } else {
      object.refreshCount = value;
    }
  }
  {
    final value = IsarCore.readLong(reader, 10);
    if (value == -9223372036854775808) {
      object.lastRefreshTime = null;
    } else {
      object.lastRefreshTime = DateTime.fromMicrosecondsSinceEpoch(
        value,
        isUtc: true,
      ).toLocal();
    }
  }
  {
    final value = IsarCore.readLong(reader, 11);
    if (value == -9223372036854775808) {
      object.refreshThreshold = null;
    } else {
      object.refreshThreshold = value;
    }
  }
  {
    if (IsarCore.readNull(reader, 12)) {
      object.hideReasoningBubbles = null;
    } else {
      object.hideReasoningBubbles = IsarCore.readBool(reader, 12);
    }
  }
  {
    if (IsarCore.readNull(reader, 13)) {
      object.autoReadReply = null;
    } else {
      object.autoReadReply = IsarCore.readBool(reader, 13);
    }
  }
  object.session = IsarCore.readLong(reader, 14);
  return object;
}

@isarProtected
dynamic deserializeCharacterCardProp(IsarReader reader, int property) {
  switch (property) {
    case 0:
      return IsarCore.readId(reader);
    case 1:
      return IsarCore.readString(reader, 1) ?? '';
    case 2:
      return IsarCore.readString(reader, 2) ?? '';
    case 3:
      return IsarCore.readString(reader, 3) ?? '';
    case 4:
      return IsarCore.readString(reader, 4) ?? '';
    case 5:
      {
        final length = IsarCore.readList(reader, 5, IsarCore.readerPtrPtr);
        {
          final reader = IsarCore.readerPtr;
          if (reader.isNull) {
            return const <String>[];
          } else {
            final list = List<String>.filled(length, '', growable: true);
            for (var i = 0; i < length; i++) {
              list[i] = IsarCore.readString(reader, i) ?? '';
            }
            IsarCore.freeReader(reader);
            return list;
          }
        }
      }
    case 6:
      {
        final length = IsarCore.readList(reader, 6, IsarCore.readerPtrPtr);
        {
          final reader = IsarCore.readerPtr;
          if (reader.isNull) {
            return const <String>[];
          } else {
            final list = List<String>.filled(length, '', growable: true);
            for (var i = 0; i < length; i++) {
              list[i] = IsarCore.readString(reader, i) ?? '';
            }
            IsarCore.freeReader(reader);
            return list;
          }
        }
      }
    case 7:
      return IsarCore.readString(reader, 7);
    case 8:
      return IsarCore.readString(reader, 8);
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
      {
        final value = IsarCore.readLong(reader, 10);
        if (value == -9223372036854775808) {
          return null;
        } else {
          return DateTime.fromMicrosecondsSinceEpoch(
            value,
            isUtc: true,
          ).toLocal();
        }
      }
    case 11:
      {
        final value = IsarCore.readLong(reader, 11);
        if (value == -9223372036854775808) {
          return null;
        } else {
          return value;
        }
      }
    case 12:
      {
        if (IsarCore.readNull(reader, 12)) {
          return null;
        } else {
          return IsarCore.readBool(reader, 12);
        }
      }
    case 13:
      {
        if (IsarCore.readNull(reader, 13)) {
          return null;
        } else {
          return IsarCore.readBool(reader, 13);
        }
      }
    case 14:
      return IsarCore.readLong(reader, 14);
    default:
      throw ArgumentError('Unknown property: $property');
  }
}

sealed class _CharacterCardUpdate {
  bool call({
    required int id,
    String? name,
    String? description,
    String? longMemory,
    String? shortMemory,
    String? avatar,
    String? shortDescription,
    int? refreshCount,
    DateTime? lastRefreshTime,
    int? refreshThreshold,
    bool? hideReasoningBubbles,
    bool? autoReadReply,
    int? session,
  });
}

class _CharacterCardUpdateImpl implements _CharacterCardUpdate {
  const _CharacterCardUpdateImpl(this.collection);

  final IsarCollection<int, CharacterCard> collection;

  @override
  bool call({
    required int id,
    Object? name = ignore,
    Object? description = ignore,
    Object? longMemory = ignore,
    Object? shortMemory = ignore,
    Object? avatar = ignore,
    Object? shortDescription = ignore,
    Object? refreshCount = ignore,
    Object? lastRefreshTime = ignore,
    Object? refreshThreshold = ignore,
    Object? hideReasoningBubbles = ignore,
    Object? autoReadReply = ignore,
    Object? session = ignore,
  }) {
    return collection.updateProperties(
          [id],
          {
            if (name != ignore) 1: name as String?,
            if (description != ignore) 2: description as String?,
            if (longMemory != ignore) 3: longMemory as String?,
            if (shortMemory != ignore) 4: shortMemory as String?,
            if (avatar != ignore) 7: avatar as String?,
            if (shortDescription != ignore) 8: shortDescription as String?,
            if (refreshCount != ignore) 9: refreshCount as int?,
            if (lastRefreshTime != ignore) 10: lastRefreshTime as DateTime?,
            if (refreshThreshold != ignore) 11: refreshThreshold as int?,
            if (hideReasoningBubbles != ignore)
              12: hideReasoningBubbles as bool?,
            if (autoReadReply != ignore) 13: autoReadReply as bool?,
            if (session != ignore) 14: session as int?,
          },
        ) >
        0;
  }
}

sealed class _CharacterCardUpdateAll {
  int call({
    required List<int> id,
    String? name,
    String? description,
    String? longMemory,
    String? shortMemory,
    String? avatar,
    String? shortDescription,
    int? refreshCount,
    DateTime? lastRefreshTime,
    int? refreshThreshold,
    bool? hideReasoningBubbles,
    bool? autoReadReply,
    int? session,
  });
}

class _CharacterCardUpdateAllImpl implements _CharacterCardUpdateAll {
  const _CharacterCardUpdateAllImpl(this.collection);

  final IsarCollection<int, CharacterCard> collection;

  @override
  int call({
    required List<int> id,
    Object? name = ignore,
    Object? description = ignore,
    Object? longMemory = ignore,
    Object? shortMemory = ignore,
    Object? avatar = ignore,
    Object? shortDescription = ignore,
    Object? refreshCount = ignore,
    Object? lastRefreshTime = ignore,
    Object? refreshThreshold = ignore,
    Object? hideReasoningBubbles = ignore,
    Object? autoReadReply = ignore,
    Object? session = ignore,
  }) {
    return collection.updateProperties(id, {
      if (name != ignore) 1: name as String?,
      if (description != ignore) 2: description as String?,
      if (longMemory != ignore) 3: longMemory as String?,
      if (shortMemory != ignore) 4: shortMemory as String?,
      if (avatar != ignore) 7: avatar as String?,
      if (shortDescription != ignore) 8: shortDescription as String?,
      if (refreshCount != ignore) 9: refreshCount as int?,
      if (lastRefreshTime != ignore) 10: lastRefreshTime as DateTime?,
      if (refreshThreshold != ignore) 11: refreshThreshold as int?,
      if (hideReasoningBubbles != ignore) 12: hideReasoningBubbles as bool?,
      if (autoReadReply != ignore) 13: autoReadReply as bool?,
      if (session != ignore) 14: session as int?,
    });
  }
}

extension CharacterCardUpdate on IsarCollection<int, CharacterCard> {
  _CharacterCardUpdate get update => _CharacterCardUpdateImpl(this);

  _CharacterCardUpdateAll get updateAll => _CharacterCardUpdateAllImpl(this);
}

sealed class _CharacterCardQueryUpdate {
  int call({
    String? name,
    String? description,
    String? longMemory,
    String? shortMemory,
    String? avatar,
    String? shortDescription,
    int? refreshCount,
    DateTime? lastRefreshTime,
    int? refreshThreshold,
    bool? hideReasoningBubbles,
    bool? autoReadReply,
    int? session,
  });
}

class _CharacterCardQueryUpdateImpl implements _CharacterCardQueryUpdate {
  const _CharacterCardQueryUpdateImpl(this.query, {this.limit});

  final IsarQuery<CharacterCard> query;
  final int? limit;

  @override
  int call({
    Object? name = ignore,
    Object? description = ignore,
    Object? longMemory = ignore,
    Object? shortMemory = ignore,
    Object? avatar = ignore,
    Object? shortDescription = ignore,
    Object? refreshCount = ignore,
    Object? lastRefreshTime = ignore,
    Object? refreshThreshold = ignore,
    Object? hideReasoningBubbles = ignore,
    Object? autoReadReply = ignore,
    Object? session = ignore,
  }) {
    return query.updateProperties(limit: limit, {
      if (name != ignore) 1: name as String?,
      if (description != ignore) 2: description as String?,
      if (longMemory != ignore) 3: longMemory as String?,
      if (shortMemory != ignore) 4: shortMemory as String?,
      if (avatar != ignore) 7: avatar as String?,
      if (shortDescription != ignore) 8: shortDescription as String?,
      if (refreshCount != ignore) 9: refreshCount as int?,
      if (lastRefreshTime != ignore) 10: lastRefreshTime as DateTime?,
      if (refreshThreshold != ignore) 11: refreshThreshold as int?,
      if (hideReasoningBubbles != ignore) 12: hideReasoningBubbles as bool?,
      if (autoReadReply != ignore) 13: autoReadReply as bool?,
      if (session != ignore) 14: session as int?,
    });
  }
}

extension CharacterCardQueryUpdate on IsarQuery<CharacterCard> {
  _CharacterCardQueryUpdate get updateFirst =>
      _CharacterCardQueryUpdateImpl(this, limit: 1);

  _CharacterCardQueryUpdate get updateAll =>
      _CharacterCardQueryUpdateImpl(this);
}

class _CharacterCardQueryBuilderUpdateImpl
    implements _CharacterCardQueryUpdate {
  const _CharacterCardQueryBuilderUpdateImpl(this.query, {this.limit});

  final QueryBuilder<CharacterCard, CharacterCard, QOperations> query;
  final int? limit;

  @override
  int call({
    Object? name = ignore,
    Object? description = ignore,
    Object? longMemory = ignore,
    Object? shortMemory = ignore,
    Object? avatar = ignore,
    Object? shortDescription = ignore,
    Object? refreshCount = ignore,
    Object? lastRefreshTime = ignore,
    Object? refreshThreshold = ignore,
    Object? hideReasoningBubbles = ignore,
    Object? autoReadReply = ignore,
    Object? session = ignore,
  }) {
    final q = query.build();
    try {
      return q.updateProperties(limit: limit, {
        if (name != ignore) 1: name as String?,
        if (description != ignore) 2: description as String?,
        if (longMemory != ignore) 3: longMemory as String?,
        if (shortMemory != ignore) 4: shortMemory as String?,
        if (avatar != ignore) 7: avatar as String?,
        if (shortDescription != ignore) 8: shortDescription as String?,
        if (refreshCount != ignore) 9: refreshCount as int?,
        if (lastRefreshTime != ignore) 10: lastRefreshTime as DateTime?,
        if (refreshThreshold != ignore) 11: refreshThreshold as int?,
        if (hideReasoningBubbles != ignore) 12: hideReasoningBubbles as bool?,
        if (autoReadReply != ignore) 13: autoReadReply as bool?,
        if (session != ignore) 14: session as int?,
      });
    } finally {
      q.close();
    }
  }
}

extension CharacterCardQueryBuilderUpdate
    on QueryBuilder<CharacterCard, CharacterCard, QOperations> {
  _CharacterCardQueryUpdate get updateFirst =>
      _CharacterCardQueryBuilderUpdateImpl(this, limit: 1);

  _CharacterCardQueryUpdate get updateAll =>
      _CharacterCardQueryBuilderUpdateImpl(this);
}

extension CharacterCardQueryFilter
    on QueryBuilder<CharacterCard, CharacterCard, QFilterCondition> {
  QueryBuilder<CharacterCard, CharacterCard, QAfterFilterCondition> idEqualTo(
    int value,
  ) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        EqualCondition(property: 0, value: value),
      );
    });
  }

  QueryBuilder<CharacterCard, CharacterCard, QAfterFilterCondition>
  idGreaterThan(int value) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        GreaterCondition(property: 0, value: value),
      );
    });
  }

  QueryBuilder<CharacterCard, CharacterCard, QAfterFilterCondition>
  idGreaterThanOrEqualTo(int value) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        GreaterOrEqualCondition(property: 0, value: value),
      );
    });
  }

  QueryBuilder<CharacterCard, CharacterCard, QAfterFilterCondition> idLessThan(
    int value,
  ) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(LessCondition(property: 0, value: value));
    });
  }

  QueryBuilder<CharacterCard, CharacterCard, QAfterFilterCondition>
  idLessThanOrEqualTo(int value) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        LessOrEqualCondition(property: 0, value: value),
      );
    });
  }

  QueryBuilder<CharacterCard, CharacterCard, QAfterFilterCondition> idBetween(
    int lower,
    int upper,
  ) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        BetweenCondition(property: 0, lower: lower, upper: upper),
      );
    });
  }

  QueryBuilder<CharacterCard, CharacterCard, QAfterFilterCondition> nameEqualTo(
    String value, {
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        EqualCondition(property: 1, value: value, caseSensitive: caseSensitive),
      );
    });
  }

  QueryBuilder<CharacterCard, CharacterCard, QAfterFilterCondition>
  nameGreaterThan(String value, {bool caseSensitive = true}) {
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

  QueryBuilder<CharacterCard, CharacterCard, QAfterFilterCondition>
  nameGreaterThanOrEqualTo(String value, {bool caseSensitive = true}) {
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

  QueryBuilder<CharacterCard, CharacterCard, QAfterFilterCondition>
  nameLessThan(String value, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        LessCondition(property: 1, value: value, caseSensitive: caseSensitive),
      );
    });
  }

  QueryBuilder<CharacterCard, CharacterCard, QAfterFilterCondition>
  nameLessThanOrEqualTo(String value, {bool caseSensitive = true}) {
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

  QueryBuilder<CharacterCard, CharacterCard, QAfterFilterCondition> nameBetween(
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

  QueryBuilder<CharacterCard, CharacterCard, QAfterFilterCondition>
  nameStartsWith(String value, {bool caseSensitive = true}) {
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

  QueryBuilder<CharacterCard, CharacterCard, QAfterFilterCondition>
  nameEndsWith(String value, {bool caseSensitive = true}) {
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

  QueryBuilder<CharacterCard, CharacterCard, QAfterFilterCondition>
  nameContains(String value, {bool caseSensitive = true}) {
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

  QueryBuilder<CharacterCard, CharacterCard, QAfterFilterCondition> nameMatches(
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

  QueryBuilder<CharacterCard, CharacterCard, QAfterFilterCondition>
  nameIsEmpty() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        const EqualCondition(property: 1, value: ''),
      );
    });
  }

  QueryBuilder<CharacterCard, CharacterCard, QAfterFilterCondition>
  nameIsNotEmpty() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        const GreaterCondition(property: 1, value: ''),
      );
    });
  }

  QueryBuilder<CharacterCard, CharacterCard, QAfterFilterCondition>
  descriptionEqualTo(String value, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        EqualCondition(property: 2, value: value, caseSensitive: caseSensitive),
      );
    });
  }

  QueryBuilder<CharacterCard, CharacterCard, QAfterFilterCondition>
  descriptionGreaterThan(String value, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        GreaterCondition(
          property: 2,
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<CharacterCard, CharacterCard, QAfterFilterCondition>
  descriptionGreaterThanOrEqualTo(String value, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        GreaterOrEqualCondition(
          property: 2,
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<CharacterCard, CharacterCard, QAfterFilterCondition>
  descriptionLessThan(String value, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        LessCondition(property: 2, value: value, caseSensitive: caseSensitive),
      );
    });
  }

  QueryBuilder<CharacterCard, CharacterCard, QAfterFilterCondition>
  descriptionLessThanOrEqualTo(String value, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        LessOrEqualCondition(
          property: 2,
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<CharacterCard, CharacterCard, QAfterFilterCondition>
  descriptionBetween(String lower, String upper, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        BetweenCondition(
          property: 2,
          lower: lower,
          upper: upper,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<CharacterCard, CharacterCard, QAfterFilterCondition>
  descriptionStartsWith(String value, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        StartsWithCondition(
          property: 2,
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<CharacterCard, CharacterCard, QAfterFilterCondition>
  descriptionEndsWith(String value, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        EndsWithCondition(
          property: 2,
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<CharacterCard, CharacterCard, QAfterFilterCondition>
  descriptionContains(String value, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        ContainsCondition(
          property: 2,
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<CharacterCard, CharacterCard, QAfterFilterCondition>
  descriptionMatches(String pattern, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        MatchesCondition(
          property: 2,
          wildcard: pattern,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<CharacterCard, CharacterCard, QAfterFilterCondition>
  descriptionIsEmpty() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        const EqualCondition(property: 2, value: ''),
      );
    });
  }

  QueryBuilder<CharacterCard, CharacterCard, QAfterFilterCondition>
  descriptionIsNotEmpty() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        const GreaterCondition(property: 2, value: ''),
      );
    });
  }

  QueryBuilder<CharacterCard, CharacterCard, QAfterFilterCondition>
  longMemoryEqualTo(String value, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        EqualCondition(property: 3, value: value, caseSensitive: caseSensitive),
      );
    });
  }

  QueryBuilder<CharacterCard, CharacterCard, QAfterFilterCondition>
  longMemoryGreaterThan(String value, {bool caseSensitive = true}) {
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

  QueryBuilder<CharacterCard, CharacterCard, QAfterFilterCondition>
  longMemoryGreaterThanOrEqualTo(String value, {bool caseSensitive = true}) {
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

  QueryBuilder<CharacterCard, CharacterCard, QAfterFilterCondition>
  longMemoryLessThan(String value, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        LessCondition(property: 3, value: value, caseSensitive: caseSensitive),
      );
    });
  }

  QueryBuilder<CharacterCard, CharacterCard, QAfterFilterCondition>
  longMemoryLessThanOrEqualTo(String value, {bool caseSensitive = true}) {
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

  QueryBuilder<CharacterCard, CharacterCard, QAfterFilterCondition>
  longMemoryBetween(String lower, String upper, {bool caseSensitive = true}) {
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

  QueryBuilder<CharacterCard, CharacterCard, QAfterFilterCondition>
  longMemoryStartsWith(String value, {bool caseSensitive = true}) {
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

  QueryBuilder<CharacterCard, CharacterCard, QAfterFilterCondition>
  longMemoryEndsWith(String value, {bool caseSensitive = true}) {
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

  QueryBuilder<CharacterCard, CharacterCard, QAfterFilterCondition>
  longMemoryContains(String value, {bool caseSensitive = true}) {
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

  QueryBuilder<CharacterCard, CharacterCard, QAfterFilterCondition>
  longMemoryMatches(String pattern, {bool caseSensitive = true}) {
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

  QueryBuilder<CharacterCard, CharacterCard, QAfterFilterCondition>
  longMemoryIsEmpty() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        const EqualCondition(property: 3, value: ''),
      );
    });
  }

  QueryBuilder<CharacterCard, CharacterCard, QAfterFilterCondition>
  longMemoryIsNotEmpty() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        const GreaterCondition(property: 3, value: ''),
      );
    });
  }

  QueryBuilder<CharacterCard, CharacterCard, QAfterFilterCondition>
  shortMemoryEqualTo(String value, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        EqualCondition(property: 4, value: value, caseSensitive: caseSensitive),
      );
    });
  }

  QueryBuilder<CharacterCard, CharacterCard, QAfterFilterCondition>
  shortMemoryGreaterThan(String value, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        GreaterCondition(
          property: 4,
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<CharacterCard, CharacterCard, QAfterFilterCondition>
  shortMemoryGreaterThanOrEqualTo(String value, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        GreaterOrEqualCondition(
          property: 4,
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<CharacterCard, CharacterCard, QAfterFilterCondition>
  shortMemoryLessThan(String value, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        LessCondition(property: 4, value: value, caseSensitive: caseSensitive),
      );
    });
  }

  QueryBuilder<CharacterCard, CharacterCard, QAfterFilterCondition>
  shortMemoryLessThanOrEqualTo(String value, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        LessOrEqualCondition(
          property: 4,
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<CharacterCard, CharacterCard, QAfterFilterCondition>
  shortMemoryBetween(String lower, String upper, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        BetweenCondition(
          property: 4,
          lower: lower,
          upper: upper,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<CharacterCard, CharacterCard, QAfterFilterCondition>
  shortMemoryStartsWith(String value, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        StartsWithCondition(
          property: 4,
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<CharacterCard, CharacterCard, QAfterFilterCondition>
  shortMemoryEndsWith(String value, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        EndsWithCondition(
          property: 4,
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<CharacterCard, CharacterCard, QAfterFilterCondition>
  shortMemoryContains(String value, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        ContainsCondition(
          property: 4,
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<CharacterCard, CharacterCard, QAfterFilterCondition>
  shortMemoryMatches(String pattern, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        MatchesCondition(
          property: 4,
          wildcard: pattern,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<CharacterCard, CharacterCard, QAfterFilterCondition>
  shortMemoryIsEmpty() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        const EqualCondition(property: 4, value: ''),
      );
    });
  }

  QueryBuilder<CharacterCard, CharacterCard, QAfterFilterCondition>
  shortMemoryIsNotEmpty() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        const GreaterCondition(property: 4, value: ''),
      );
    });
  }

  QueryBuilder<CharacterCard, CharacterCard, QAfterFilterCondition>
  longMemoryHistoryElementEqualTo(String value, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        EqualCondition(property: 5, value: value, caseSensitive: caseSensitive),
      );
    });
  }

  QueryBuilder<CharacterCard, CharacterCard, QAfterFilterCondition>
  longMemoryHistoryElementGreaterThan(
    String value, {
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        GreaterCondition(
          property: 5,
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<CharacterCard, CharacterCard, QAfterFilterCondition>
  longMemoryHistoryElementGreaterThanOrEqualTo(
    String value, {
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        GreaterOrEqualCondition(
          property: 5,
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<CharacterCard, CharacterCard, QAfterFilterCondition>
  longMemoryHistoryElementLessThan(String value, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        LessCondition(property: 5, value: value, caseSensitive: caseSensitive),
      );
    });
  }

  QueryBuilder<CharacterCard, CharacterCard, QAfterFilterCondition>
  longMemoryHistoryElementLessThanOrEqualTo(
    String value, {
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        LessOrEqualCondition(
          property: 5,
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<CharacterCard, CharacterCard, QAfterFilterCondition>
  longMemoryHistoryElementBetween(
    String lower,
    String upper, {
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        BetweenCondition(
          property: 5,
          lower: lower,
          upper: upper,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<CharacterCard, CharacterCard, QAfterFilterCondition>
  longMemoryHistoryElementStartsWith(
    String value, {
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        StartsWithCondition(
          property: 5,
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<CharacterCard, CharacterCard, QAfterFilterCondition>
  longMemoryHistoryElementEndsWith(String value, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        EndsWithCondition(
          property: 5,
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<CharacterCard, CharacterCard, QAfterFilterCondition>
  longMemoryHistoryElementContains(String value, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        ContainsCondition(
          property: 5,
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<CharacterCard, CharacterCard, QAfterFilterCondition>
  longMemoryHistoryElementMatches(String pattern, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        MatchesCondition(
          property: 5,
          wildcard: pattern,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<CharacterCard, CharacterCard, QAfterFilterCondition>
  longMemoryHistoryElementIsEmpty() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        const EqualCondition(property: 5, value: ''),
      );
    });
  }

  QueryBuilder<CharacterCard, CharacterCard, QAfterFilterCondition>
  longMemoryHistoryElementIsNotEmpty() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        const GreaterCondition(property: 5, value: ''),
      );
    });
  }

  QueryBuilder<CharacterCard, CharacterCard, QAfterFilterCondition>
  longMemoryHistoryIsEmpty() {
    return not().longMemoryHistoryIsNotEmpty();
  }

  QueryBuilder<CharacterCard, CharacterCard, QAfterFilterCondition>
  longMemoryHistoryIsNotEmpty() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        const GreaterOrEqualCondition(property: 5, value: null),
      );
    });
  }

  QueryBuilder<CharacterCard, CharacterCard, QAfterFilterCondition>
  shortMemoryHistoryElementEqualTo(String value, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        EqualCondition(property: 6, value: value, caseSensitive: caseSensitive),
      );
    });
  }

  QueryBuilder<CharacterCard, CharacterCard, QAfterFilterCondition>
  shortMemoryHistoryElementGreaterThan(
    String value, {
    bool caseSensitive = true,
  }) {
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

  QueryBuilder<CharacterCard, CharacterCard, QAfterFilterCondition>
  shortMemoryHistoryElementGreaterThanOrEqualTo(
    String value, {
    bool caseSensitive = true,
  }) {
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

  QueryBuilder<CharacterCard, CharacterCard, QAfterFilterCondition>
  shortMemoryHistoryElementLessThan(String value, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        LessCondition(property: 6, value: value, caseSensitive: caseSensitive),
      );
    });
  }

  QueryBuilder<CharacterCard, CharacterCard, QAfterFilterCondition>
  shortMemoryHistoryElementLessThanOrEqualTo(
    String value, {
    bool caseSensitive = true,
  }) {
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

  QueryBuilder<CharacterCard, CharacterCard, QAfterFilterCondition>
  shortMemoryHistoryElementBetween(
    String lower,
    String upper, {
    bool caseSensitive = true,
  }) {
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

  QueryBuilder<CharacterCard, CharacterCard, QAfterFilterCondition>
  shortMemoryHistoryElementStartsWith(
    String value, {
    bool caseSensitive = true,
  }) {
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

  QueryBuilder<CharacterCard, CharacterCard, QAfterFilterCondition>
  shortMemoryHistoryElementEndsWith(String value, {bool caseSensitive = true}) {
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

  QueryBuilder<CharacterCard, CharacterCard, QAfterFilterCondition>
  shortMemoryHistoryElementContains(String value, {bool caseSensitive = true}) {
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

  QueryBuilder<CharacterCard, CharacterCard, QAfterFilterCondition>
  shortMemoryHistoryElementMatches(
    String pattern, {
    bool caseSensitive = true,
  }) {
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

  QueryBuilder<CharacterCard, CharacterCard, QAfterFilterCondition>
  shortMemoryHistoryElementIsEmpty() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        const EqualCondition(property: 6, value: ''),
      );
    });
  }

  QueryBuilder<CharacterCard, CharacterCard, QAfterFilterCondition>
  shortMemoryHistoryElementIsNotEmpty() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        const GreaterCondition(property: 6, value: ''),
      );
    });
  }

  QueryBuilder<CharacterCard, CharacterCard, QAfterFilterCondition>
  shortMemoryHistoryIsEmpty() {
    return not().shortMemoryHistoryIsNotEmpty();
  }

  QueryBuilder<CharacterCard, CharacterCard, QAfterFilterCondition>
  shortMemoryHistoryIsNotEmpty() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        const GreaterOrEqualCondition(property: 6, value: null),
      );
    });
  }

  QueryBuilder<CharacterCard, CharacterCard, QAfterFilterCondition>
  avatarIsNull() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(const IsNullCondition(property: 7));
    });
  }

  QueryBuilder<CharacterCard, CharacterCard, QAfterFilterCondition>
  avatarIsNotNull() {
    return QueryBuilder.apply(not(), (query) {
      return query.addFilterCondition(const IsNullCondition(property: 7));
    });
  }

  QueryBuilder<CharacterCard, CharacterCard, QAfterFilterCondition>
  avatarEqualTo(String? value, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        EqualCondition(property: 7, value: value, caseSensitive: caseSensitive),
      );
    });
  }

  QueryBuilder<CharacterCard, CharacterCard, QAfterFilterCondition>
  avatarGreaterThan(String? value, {bool caseSensitive = true}) {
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

  QueryBuilder<CharacterCard, CharacterCard, QAfterFilterCondition>
  avatarGreaterThanOrEqualTo(String? value, {bool caseSensitive = true}) {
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

  QueryBuilder<CharacterCard, CharacterCard, QAfterFilterCondition>
  avatarLessThan(String? value, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        LessCondition(property: 7, value: value, caseSensitive: caseSensitive),
      );
    });
  }

  QueryBuilder<CharacterCard, CharacterCard, QAfterFilterCondition>
  avatarLessThanOrEqualTo(String? value, {bool caseSensitive = true}) {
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

  QueryBuilder<CharacterCard, CharacterCard, QAfterFilterCondition>
  avatarBetween(String? lower, String? upper, {bool caseSensitive = true}) {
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

  QueryBuilder<CharacterCard, CharacterCard, QAfterFilterCondition>
  avatarStartsWith(String value, {bool caseSensitive = true}) {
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

  QueryBuilder<CharacterCard, CharacterCard, QAfterFilterCondition>
  avatarEndsWith(String value, {bool caseSensitive = true}) {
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

  QueryBuilder<CharacterCard, CharacterCard, QAfterFilterCondition>
  avatarContains(String value, {bool caseSensitive = true}) {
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

  QueryBuilder<CharacterCard, CharacterCard, QAfterFilterCondition>
  avatarMatches(String pattern, {bool caseSensitive = true}) {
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

  QueryBuilder<CharacterCard, CharacterCard, QAfterFilterCondition>
  avatarIsEmpty() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        const EqualCondition(property: 7, value: ''),
      );
    });
  }

  QueryBuilder<CharacterCard, CharacterCard, QAfterFilterCondition>
  avatarIsNotEmpty() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        const GreaterCondition(property: 7, value: ''),
      );
    });
  }

  QueryBuilder<CharacterCard, CharacterCard, QAfterFilterCondition>
  shortDescriptionIsNull() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(const IsNullCondition(property: 8));
    });
  }

  QueryBuilder<CharacterCard, CharacterCard, QAfterFilterCondition>
  shortDescriptionIsNotNull() {
    return QueryBuilder.apply(not(), (query) {
      return query.addFilterCondition(const IsNullCondition(property: 8));
    });
  }

  QueryBuilder<CharacterCard, CharacterCard, QAfterFilterCondition>
  shortDescriptionEqualTo(String? value, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        EqualCondition(property: 8, value: value, caseSensitive: caseSensitive),
      );
    });
  }

  QueryBuilder<CharacterCard, CharacterCard, QAfterFilterCondition>
  shortDescriptionGreaterThan(String? value, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        GreaterCondition(
          property: 8,
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<CharacterCard, CharacterCard, QAfterFilterCondition>
  shortDescriptionGreaterThanOrEqualTo(
    String? value, {
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        GreaterOrEqualCondition(
          property: 8,
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<CharacterCard, CharacterCard, QAfterFilterCondition>
  shortDescriptionLessThan(String? value, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        LessCondition(property: 8, value: value, caseSensitive: caseSensitive),
      );
    });
  }

  QueryBuilder<CharacterCard, CharacterCard, QAfterFilterCondition>
  shortDescriptionLessThanOrEqualTo(
    String? value, {
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        LessOrEqualCondition(
          property: 8,
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<CharacterCard, CharacterCard, QAfterFilterCondition>
  shortDescriptionBetween(
    String? lower,
    String? upper, {
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        BetweenCondition(
          property: 8,
          lower: lower,
          upper: upper,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<CharacterCard, CharacterCard, QAfterFilterCondition>
  shortDescriptionStartsWith(String value, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        StartsWithCondition(
          property: 8,
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<CharacterCard, CharacterCard, QAfterFilterCondition>
  shortDescriptionEndsWith(String value, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        EndsWithCondition(
          property: 8,
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<CharacterCard, CharacterCard, QAfterFilterCondition>
  shortDescriptionContains(String value, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        ContainsCondition(
          property: 8,
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<CharacterCard, CharacterCard, QAfterFilterCondition>
  shortDescriptionMatches(String pattern, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        MatchesCondition(
          property: 8,
          wildcard: pattern,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<CharacterCard, CharacterCard, QAfterFilterCondition>
  shortDescriptionIsEmpty() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        const EqualCondition(property: 8, value: ''),
      );
    });
  }

  QueryBuilder<CharacterCard, CharacterCard, QAfterFilterCondition>
  shortDescriptionIsNotEmpty() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        const GreaterCondition(property: 8, value: ''),
      );
    });
  }

  QueryBuilder<CharacterCard, CharacterCard, QAfterFilterCondition>
  refreshCountIsNull() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(const IsNullCondition(property: 9));
    });
  }

  QueryBuilder<CharacterCard, CharacterCard, QAfterFilterCondition>
  refreshCountIsNotNull() {
    return QueryBuilder.apply(not(), (query) {
      return query.addFilterCondition(const IsNullCondition(property: 9));
    });
  }

  QueryBuilder<CharacterCard, CharacterCard, QAfterFilterCondition>
  refreshCountEqualTo(int? value) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        EqualCondition(property: 9, value: value),
      );
    });
  }

  QueryBuilder<CharacterCard, CharacterCard, QAfterFilterCondition>
  refreshCountGreaterThan(int? value) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        GreaterCondition(property: 9, value: value),
      );
    });
  }

  QueryBuilder<CharacterCard, CharacterCard, QAfterFilterCondition>
  refreshCountGreaterThanOrEqualTo(int? value) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        GreaterOrEqualCondition(property: 9, value: value),
      );
    });
  }

  QueryBuilder<CharacterCard, CharacterCard, QAfterFilterCondition>
  refreshCountLessThan(int? value) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(LessCondition(property: 9, value: value));
    });
  }

  QueryBuilder<CharacterCard, CharacterCard, QAfterFilterCondition>
  refreshCountLessThanOrEqualTo(int? value) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        LessOrEqualCondition(property: 9, value: value),
      );
    });
  }

  QueryBuilder<CharacterCard, CharacterCard, QAfterFilterCondition>
  refreshCountBetween(int? lower, int? upper) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        BetweenCondition(property: 9, lower: lower, upper: upper),
      );
    });
  }

  QueryBuilder<CharacterCard, CharacterCard, QAfterFilterCondition>
  lastRefreshTimeIsNull() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(const IsNullCondition(property: 10));
    });
  }

  QueryBuilder<CharacterCard, CharacterCard, QAfterFilterCondition>
  lastRefreshTimeIsNotNull() {
    return QueryBuilder.apply(not(), (query) {
      return query.addFilterCondition(const IsNullCondition(property: 10));
    });
  }

  QueryBuilder<CharacterCard, CharacterCard, QAfterFilterCondition>
  lastRefreshTimeEqualTo(DateTime? value) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        EqualCondition(property: 10, value: value),
      );
    });
  }

  QueryBuilder<CharacterCard, CharacterCard, QAfterFilterCondition>
  lastRefreshTimeGreaterThan(DateTime? value) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        GreaterCondition(property: 10, value: value),
      );
    });
  }

  QueryBuilder<CharacterCard, CharacterCard, QAfterFilterCondition>
  lastRefreshTimeGreaterThanOrEqualTo(DateTime? value) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        GreaterOrEqualCondition(property: 10, value: value),
      );
    });
  }

  QueryBuilder<CharacterCard, CharacterCard, QAfterFilterCondition>
  lastRefreshTimeLessThan(DateTime? value) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        LessCondition(property: 10, value: value),
      );
    });
  }

  QueryBuilder<CharacterCard, CharacterCard, QAfterFilterCondition>
  lastRefreshTimeLessThanOrEqualTo(DateTime? value) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        LessOrEqualCondition(property: 10, value: value),
      );
    });
  }

  QueryBuilder<CharacterCard, CharacterCard, QAfterFilterCondition>
  lastRefreshTimeBetween(DateTime? lower, DateTime? upper) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        BetweenCondition(property: 10, lower: lower, upper: upper),
      );
    });
  }

  QueryBuilder<CharacterCard, CharacterCard, QAfterFilterCondition>
  refreshThresholdIsNull() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(const IsNullCondition(property: 11));
    });
  }

  QueryBuilder<CharacterCard, CharacterCard, QAfterFilterCondition>
  refreshThresholdIsNotNull() {
    return QueryBuilder.apply(not(), (query) {
      return query.addFilterCondition(const IsNullCondition(property: 11));
    });
  }

  QueryBuilder<CharacterCard, CharacterCard, QAfterFilterCondition>
  refreshThresholdEqualTo(int? value) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        EqualCondition(property: 11, value: value),
      );
    });
  }

  QueryBuilder<CharacterCard, CharacterCard, QAfterFilterCondition>
  refreshThresholdGreaterThan(int? value) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        GreaterCondition(property: 11, value: value),
      );
    });
  }

  QueryBuilder<CharacterCard, CharacterCard, QAfterFilterCondition>
  refreshThresholdGreaterThanOrEqualTo(int? value) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        GreaterOrEqualCondition(property: 11, value: value),
      );
    });
  }

  QueryBuilder<CharacterCard, CharacterCard, QAfterFilterCondition>
  refreshThresholdLessThan(int? value) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        LessCondition(property: 11, value: value),
      );
    });
  }

  QueryBuilder<CharacterCard, CharacterCard, QAfterFilterCondition>
  refreshThresholdLessThanOrEqualTo(int? value) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        LessOrEqualCondition(property: 11, value: value),
      );
    });
  }

  QueryBuilder<CharacterCard, CharacterCard, QAfterFilterCondition>
  refreshThresholdBetween(int? lower, int? upper) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        BetweenCondition(property: 11, lower: lower, upper: upper),
      );
    });
  }

  QueryBuilder<CharacterCard, CharacterCard, QAfterFilterCondition>
  hideReasoningBubblesIsNull() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(const IsNullCondition(property: 12));
    });
  }

  QueryBuilder<CharacterCard, CharacterCard, QAfterFilterCondition>
  hideReasoningBubblesIsNotNull() {
    return QueryBuilder.apply(not(), (query) {
      return query.addFilterCondition(const IsNullCondition(property: 12));
    });
  }

  QueryBuilder<CharacterCard, CharacterCard, QAfterFilterCondition>
  hideReasoningBubblesEqualTo(bool? value) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        EqualCondition(property: 12, value: value),
      );
    });
  }

  QueryBuilder<CharacterCard, CharacterCard, QAfterFilterCondition>
  autoReadReplyIsNull() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(const IsNullCondition(property: 13));
    });
  }

  QueryBuilder<CharacterCard, CharacterCard, QAfterFilterCondition>
  autoReadReplyIsNotNull() {
    return QueryBuilder.apply(not(), (query) {
      return query.addFilterCondition(const IsNullCondition(property: 13));
    });
  }

  QueryBuilder<CharacterCard, CharacterCard, QAfterFilterCondition>
  autoReadReplyEqualTo(bool? value) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        EqualCondition(property: 13, value: value),
      );
    });
  }

  QueryBuilder<CharacterCard, CharacterCard, QAfterFilterCondition>
  sessionEqualTo(int value) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        EqualCondition(property: 14, value: value),
      );
    });
  }

  QueryBuilder<CharacterCard, CharacterCard, QAfterFilterCondition>
  sessionGreaterThan(int value) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        GreaterCondition(property: 14, value: value),
      );
    });
  }

  QueryBuilder<CharacterCard, CharacterCard, QAfterFilterCondition>
  sessionGreaterThanOrEqualTo(int value) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        GreaterOrEqualCondition(property: 14, value: value),
      );
    });
  }

  QueryBuilder<CharacterCard, CharacterCard, QAfterFilterCondition>
  sessionLessThan(int value) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        LessCondition(property: 14, value: value),
      );
    });
  }

  QueryBuilder<CharacterCard, CharacterCard, QAfterFilterCondition>
  sessionLessThanOrEqualTo(int value) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        LessOrEqualCondition(property: 14, value: value),
      );
    });
  }

  QueryBuilder<CharacterCard, CharacterCard, QAfterFilterCondition>
  sessionBetween(int lower, int upper) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        BetweenCondition(property: 14, lower: lower, upper: upper),
      );
    });
  }
}

extension CharacterCardQueryObject
    on QueryBuilder<CharacterCard, CharacterCard, QFilterCondition> {}

extension CharacterCardQuerySortBy
    on QueryBuilder<CharacterCard, CharacterCard, QSortBy> {
  QueryBuilder<CharacterCard, CharacterCard, QAfterSortBy> sortById() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(0);
    });
  }

  QueryBuilder<CharacterCard, CharacterCard, QAfterSortBy> sortByIdDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(0, sort: Sort.desc);
    });
  }

  QueryBuilder<CharacterCard, CharacterCard, QAfterSortBy> sortByName({
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(1, caseSensitive: caseSensitive);
    });
  }

  QueryBuilder<CharacterCard, CharacterCard, QAfterSortBy> sortByNameDesc({
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(1, sort: Sort.desc, caseSensitive: caseSensitive);
    });
  }

  QueryBuilder<CharacterCard, CharacterCard, QAfterSortBy> sortByDescription({
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(2, caseSensitive: caseSensitive);
    });
  }

  QueryBuilder<CharacterCard, CharacterCard, QAfterSortBy>
  sortByDescriptionDesc({bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(2, sort: Sort.desc, caseSensitive: caseSensitive);
    });
  }

  QueryBuilder<CharacterCard, CharacterCard, QAfterSortBy> sortByLongMemory({
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(3, caseSensitive: caseSensitive);
    });
  }

  QueryBuilder<CharacterCard, CharacterCard, QAfterSortBy>
  sortByLongMemoryDesc({bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(3, sort: Sort.desc, caseSensitive: caseSensitive);
    });
  }

  QueryBuilder<CharacterCard, CharacterCard, QAfterSortBy> sortByShortMemory({
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(4, caseSensitive: caseSensitive);
    });
  }

  QueryBuilder<CharacterCard, CharacterCard, QAfterSortBy>
  sortByShortMemoryDesc({bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(4, sort: Sort.desc, caseSensitive: caseSensitive);
    });
  }

  QueryBuilder<CharacterCard, CharacterCard, QAfterSortBy> sortByAvatar({
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(7, caseSensitive: caseSensitive);
    });
  }

  QueryBuilder<CharacterCard, CharacterCard, QAfterSortBy> sortByAvatarDesc({
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(7, sort: Sort.desc, caseSensitive: caseSensitive);
    });
  }

  QueryBuilder<CharacterCard, CharacterCard, QAfterSortBy>
  sortByShortDescription({bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(8, caseSensitive: caseSensitive);
    });
  }

  QueryBuilder<CharacterCard, CharacterCard, QAfterSortBy>
  sortByShortDescriptionDesc({bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(8, sort: Sort.desc, caseSensitive: caseSensitive);
    });
  }

  QueryBuilder<CharacterCard, CharacterCard, QAfterSortBy>
  sortByRefreshCount() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(9);
    });
  }

  QueryBuilder<CharacterCard, CharacterCard, QAfterSortBy>
  sortByRefreshCountDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(9, sort: Sort.desc);
    });
  }

  QueryBuilder<CharacterCard, CharacterCard, QAfterSortBy>
  sortByLastRefreshTime() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(10);
    });
  }

  QueryBuilder<CharacterCard, CharacterCard, QAfterSortBy>
  sortByLastRefreshTimeDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(10, sort: Sort.desc);
    });
  }

  QueryBuilder<CharacterCard, CharacterCard, QAfterSortBy>
  sortByRefreshThreshold() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(11);
    });
  }

  QueryBuilder<CharacterCard, CharacterCard, QAfterSortBy>
  sortByRefreshThresholdDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(11, sort: Sort.desc);
    });
  }

  QueryBuilder<CharacterCard, CharacterCard, QAfterSortBy>
  sortByHideReasoningBubbles() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(12);
    });
  }

  QueryBuilder<CharacterCard, CharacterCard, QAfterSortBy>
  sortByHideReasoningBubblesDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(12, sort: Sort.desc);
    });
  }

  QueryBuilder<CharacterCard, CharacterCard, QAfterSortBy>
  sortByAutoReadReply() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(13);
    });
  }

  QueryBuilder<CharacterCard, CharacterCard, QAfterSortBy>
  sortByAutoReadReplyDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(13, sort: Sort.desc);
    });
  }

  QueryBuilder<CharacterCard, CharacterCard, QAfterSortBy> sortBySession() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(14);
    });
  }

  QueryBuilder<CharacterCard, CharacterCard, QAfterSortBy> sortBySessionDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(14, sort: Sort.desc);
    });
  }
}

extension CharacterCardQuerySortThenBy
    on QueryBuilder<CharacterCard, CharacterCard, QSortThenBy> {
  QueryBuilder<CharacterCard, CharacterCard, QAfterSortBy> thenById() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(0);
    });
  }

  QueryBuilder<CharacterCard, CharacterCard, QAfterSortBy> thenByIdDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(0, sort: Sort.desc);
    });
  }

  QueryBuilder<CharacterCard, CharacterCard, QAfterSortBy> thenByName({
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(1, caseSensitive: caseSensitive);
    });
  }

  QueryBuilder<CharacterCard, CharacterCard, QAfterSortBy> thenByNameDesc({
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(1, sort: Sort.desc, caseSensitive: caseSensitive);
    });
  }

  QueryBuilder<CharacterCard, CharacterCard, QAfterSortBy> thenByDescription({
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(2, caseSensitive: caseSensitive);
    });
  }

  QueryBuilder<CharacterCard, CharacterCard, QAfterSortBy>
  thenByDescriptionDesc({bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(2, sort: Sort.desc, caseSensitive: caseSensitive);
    });
  }

  QueryBuilder<CharacterCard, CharacterCard, QAfterSortBy> thenByLongMemory({
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(3, caseSensitive: caseSensitive);
    });
  }

  QueryBuilder<CharacterCard, CharacterCard, QAfterSortBy>
  thenByLongMemoryDesc({bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(3, sort: Sort.desc, caseSensitive: caseSensitive);
    });
  }

  QueryBuilder<CharacterCard, CharacterCard, QAfterSortBy> thenByShortMemory({
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(4, caseSensitive: caseSensitive);
    });
  }

  QueryBuilder<CharacterCard, CharacterCard, QAfterSortBy>
  thenByShortMemoryDesc({bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(4, sort: Sort.desc, caseSensitive: caseSensitive);
    });
  }

  QueryBuilder<CharacterCard, CharacterCard, QAfterSortBy> thenByAvatar({
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(7, caseSensitive: caseSensitive);
    });
  }

  QueryBuilder<CharacterCard, CharacterCard, QAfterSortBy> thenByAvatarDesc({
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(7, sort: Sort.desc, caseSensitive: caseSensitive);
    });
  }

  QueryBuilder<CharacterCard, CharacterCard, QAfterSortBy>
  thenByShortDescription({bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(8, caseSensitive: caseSensitive);
    });
  }

  QueryBuilder<CharacterCard, CharacterCard, QAfterSortBy>
  thenByShortDescriptionDesc({bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(8, sort: Sort.desc, caseSensitive: caseSensitive);
    });
  }

  QueryBuilder<CharacterCard, CharacterCard, QAfterSortBy>
  thenByRefreshCount() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(9);
    });
  }

  QueryBuilder<CharacterCard, CharacterCard, QAfterSortBy>
  thenByRefreshCountDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(9, sort: Sort.desc);
    });
  }

  QueryBuilder<CharacterCard, CharacterCard, QAfterSortBy>
  thenByLastRefreshTime() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(10);
    });
  }

  QueryBuilder<CharacterCard, CharacterCard, QAfterSortBy>
  thenByLastRefreshTimeDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(10, sort: Sort.desc);
    });
  }

  QueryBuilder<CharacterCard, CharacterCard, QAfterSortBy>
  thenByRefreshThreshold() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(11);
    });
  }

  QueryBuilder<CharacterCard, CharacterCard, QAfterSortBy>
  thenByRefreshThresholdDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(11, sort: Sort.desc);
    });
  }

  QueryBuilder<CharacterCard, CharacterCard, QAfterSortBy>
  thenByHideReasoningBubbles() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(12);
    });
  }

  QueryBuilder<CharacterCard, CharacterCard, QAfterSortBy>
  thenByHideReasoningBubblesDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(12, sort: Sort.desc);
    });
  }

  QueryBuilder<CharacterCard, CharacterCard, QAfterSortBy>
  thenByAutoReadReply() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(13);
    });
  }

  QueryBuilder<CharacterCard, CharacterCard, QAfterSortBy>
  thenByAutoReadReplyDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(13, sort: Sort.desc);
    });
  }

  QueryBuilder<CharacterCard, CharacterCard, QAfterSortBy> thenBySession() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(14);
    });
  }

  QueryBuilder<CharacterCard, CharacterCard, QAfterSortBy> thenBySessionDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(14, sort: Sort.desc);
    });
  }
}

extension CharacterCardQueryWhereDistinct
    on QueryBuilder<CharacterCard, CharacterCard, QDistinct> {
  QueryBuilder<CharacterCard, CharacterCard, QAfterDistinct> distinctByName({
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addDistinctBy(1, caseSensitive: caseSensitive);
    });
  }

  QueryBuilder<CharacterCard, CharacterCard, QAfterDistinct>
  distinctByDescription({bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addDistinctBy(2, caseSensitive: caseSensitive);
    });
  }

  QueryBuilder<CharacterCard, CharacterCard, QAfterDistinct>
  distinctByLongMemory({bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addDistinctBy(3, caseSensitive: caseSensitive);
    });
  }

  QueryBuilder<CharacterCard, CharacterCard, QAfterDistinct>
  distinctByShortMemory({bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addDistinctBy(4, caseSensitive: caseSensitive);
    });
  }

  QueryBuilder<CharacterCard, CharacterCard, QAfterDistinct>
  distinctByLongMemoryHistory() {
    return QueryBuilder.apply(this, (query) {
      return query.addDistinctBy(5);
    });
  }

  QueryBuilder<CharacterCard, CharacterCard, QAfterDistinct>
  distinctByShortMemoryHistory() {
    return QueryBuilder.apply(this, (query) {
      return query.addDistinctBy(6);
    });
  }

  QueryBuilder<CharacterCard, CharacterCard, QAfterDistinct> distinctByAvatar({
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addDistinctBy(7, caseSensitive: caseSensitive);
    });
  }

  QueryBuilder<CharacterCard, CharacterCard, QAfterDistinct>
  distinctByShortDescription({bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addDistinctBy(8, caseSensitive: caseSensitive);
    });
  }

  QueryBuilder<CharacterCard, CharacterCard, QAfterDistinct>
  distinctByRefreshCount() {
    return QueryBuilder.apply(this, (query) {
      return query.addDistinctBy(9);
    });
  }

  QueryBuilder<CharacterCard, CharacterCard, QAfterDistinct>
  distinctByLastRefreshTime() {
    return QueryBuilder.apply(this, (query) {
      return query.addDistinctBy(10);
    });
  }

  QueryBuilder<CharacterCard, CharacterCard, QAfterDistinct>
  distinctByRefreshThreshold() {
    return QueryBuilder.apply(this, (query) {
      return query.addDistinctBy(11);
    });
  }

  QueryBuilder<CharacterCard, CharacterCard, QAfterDistinct>
  distinctByHideReasoningBubbles() {
    return QueryBuilder.apply(this, (query) {
      return query.addDistinctBy(12);
    });
  }

  QueryBuilder<CharacterCard, CharacterCard, QAfterDistinct>
  distinctByAutoReadReply() {
    return QueryBuilder.apply(this, (query) {
      return query.addDistinctBy(13);
    });
  }

  QueryBuilder<CharacterCard, CharacterCard, QAfterDistinct>
  distinctBySession() {
    return QueryBuilder.apply(this, (query) {
      return query.addDistinctBy(14);
    });
  }
}

extension CharacterCardQueryProperty1
    on QueryBuilder<CharacterCard, CharacterCard, QProperty> {
  QueryBuilder<CharacterCard, int, QAfterProperty> idProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addProperty(0);
    });
  }

  QueryBuilder<CharacterCard, String, QAfterProperty> nameProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addProperty(1);
    });
  }

  QueryBuilder<CharacterCard, String, QAfterProperty> descriptionProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addProperty(2);
    });
  }

  QueryBuilder<CharacterCard, String, QAfterProperty> longMemoryProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addProperty(3);
    });
  }

  QueryBuilder<CharacterCard, String, QAfterProperty> shortMemoryProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addProperty(4);
    });
  }

  QueryBuilder<CharacterCard, List<String>, QAfterProperty>
  longMemoryHistoryProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addProperty(5);
    });
  }

  QueryBuilder<CharacterCard, List<String>, QAfterProperty>
  shortMemoryHistoryProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addProperty(6);
    });
  }

  QueryBuilder<CharacterCard, String?, QAfterProperty> avatarProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addProperty(7);
    });
  }

  QueryBuilder<CharacterCard, String?, QAfterProperty>
  shortDescriptionProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addProperty(8);
    });
  }

  QueryBuilder<CharacterCard, int?, QAfterProperty> refreshCountProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addProperty(9);
    });
  }

  QueryBuilder<CharacterCard, DateTime?, QAfterProperty>
  lastRefreshTimeProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addProperty(10);
    });
  }

  QueryBuilder<CharacterCard, int?, QAfterProperty> refreshThresholdProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addProperty(11);
    });
  }

  QueryBuilder<CharacterCard, bool?, QAfterProperty>
  hideReasoningBubblesProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addProperty(12);
    });
  }

  QueryBuilder<CharacterCard, bool?, QAfterProperty> autoReadReplyProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addProperty(13);
    });
  }

  QueryBuilder<CharacterCard, int, QAfterProperty> sessionProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addProperty(14);
    });
  }
}

extension CharacterCardQueryProperty2<R>
    on QueryBuilder<CharacterCard, R, QAfterProperty> {
  QueryBuilder<CharacterCard, (R, int), QAfterProperty> idProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addProperty(0);
    });
  }

  QueryBuilder<CharacterCard, (R, String), QAfterProperty> nameProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addProperty(1);
    });
  }

  QueryBuilder<CharacterCard, (R, String), QAfterProperty>
  descriptionProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addProperty(2);
    });
  }

  QueryBuilder<CharacterCard, (R, String), QAfterProperty>
  longMemoryProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addProperty(3);
    });
  }

  QueryBuilder<CharacterCard, (R, String), QAfterProperty>
  shortMemoryProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addProperty(4);
    });
  }

  QueryBuilder<CharacterCard, (R, List<String>), QAfterProperty>
  longMemoryHistoryProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addProperty(5);
    });
  }

  QueryBuilder<CharacterCard, (R, List<String>), QAfterProperty>
  shortMemoryHistoryProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addProperty(6);
    });
  }

  QueryBuilder<CharacterCard, (R, String?), QAfterProperty> avatarProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addProperty(7);
    });
  }

  QueryBuilder<CharacterCard, (R, String?), QAfterProperty>
  shortDescriptionProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addProperty(8);
    });
  }

  QueryBuilder<CharacterCard, (R, int?), QAfterProperty>
  refreshCountProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addProperty(9);
    });
  }

  QueryBuilder<CharacterCard, (R, DateTime?), QAfterProperty>
  lastRefreshTimeProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addProperty(10);
    });
  }

  QueryBuilder<CharacterCard, (R, int?), QAfterProperty>
  refreshThresholdProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addProperty(11);
    });
  }

  QueryBuilder<CharacterCard, (R, bool?), QAfterProperty>
  hideReasoningBubblesProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addProperty(12);
    });
  }

  QueryBuilder<CharacterCard, (R, bool?), QAfterProperty>
  autoReadReplyProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addProperty(13);
    });
  }

  QueryBuilder<CharacterCard, (R, int), QAfterProperty> sessionProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addProperty(14);
    });
  }
}

extension CharacterCardQueryProperty3<R1, R2>
    on QueryBuilder<CharacterCard, (R1, R2), QAfterProperty> {
  QueryBuilder<CharacterCard, (R1, R2, int), QOperations> idProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addProperty(0);
    });
  }

  QueryBuilder<CharacterCard, (R1, R2, String), QOperations> nameProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addProperty(1);
    });
  }

  QueryBuilder<CharacterCard, (R1, R2, String), QOperations>
  descriptionProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addProperty(2);
    });
  }

  QueryBuilder<CharacterCard, (R1, R2, String), QOperations>
  longMemoryProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addProperty(3);
    });
  }

  QueryBuilder<CharacterCard, (R1, R2, String), QOperations>
  shortMemoryProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addProperty(4);
    });
  }

  QueryBuilder<CharacterCard, (R1, R2, List<String>), QOperations>
  longMemoryHistoryProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addProperty(5);
    });
  }

  QueryBuilder<CharacterCard, (R1, R2, List<String>), QOperations>
  shortMemoryHistoryProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addProperty(6);
    });
  }

  QueryBuilder<CharacterCard, (R1, R2, String?), QOperations> avatarProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addProperty(7);
    });
  }

  QueryBuilder<CharacterCard, (R1, R2, String?), QOperations>
  shortDescriptionProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addProperty(8);
    });
  }

  QueryBuilder<CharacterCard, (R1, R2, int?), QOperations>
  refreshCountProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addProperty(9);
    });
  }

  QueryBuilder<CharacterCard, (R1, R2, DateTime?), QOperations>
  lastRefreshTimeProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addProperty(10);
    });
  }

  QueryBuilder<CharacterCard, (R1, R2, int?), QOperations>
  refreshThresholdProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addProperty(11);
    });
  }

  QueryBuilder<CharacterCard, (R1, R2, bool?), QOperations>
  hideReasoningBubblesProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addProperty(12);
    });
  }

  QueryBuilder<CharacterCard, (R1, R2, bool?), QOperations>
  autoReadReplyProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addProperty(13);
    });
  }

  QueryBuilder<CharacterCard, (R1, R2, int), QOperations> sessionProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addProperty(14);
    });
  }
}
