// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'app_database.dart';

// ignore_for_file: type=lint
class $ProvidersTable extends Providers
    with TableInfo<$ProvidersTable, Provider> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $ProvidersTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _slugMeta = const VerificationMeta('slug');
  @override
  late final GeneratedColumn<String> slug = GeneratedColumn<String>(
    'slug',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _nameMeta = const VerificationMeta('name');
  @override
  late final GeneratedColumn<String> name = GeneratedColumn<String>(
    'name',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _baseUrlMeta = const VerificationMeta(
    'baseUrl',
  );
  @override
  late final GeneratedColumn<String> baseUrl = GeneratedColumn<String>(
    'base_url',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _apiKeyUrlMeta = const VerificationMeta(
    'apiKeyUrl',
  );
  @override
  late final GeneratedColumn<String> apiKeyUrl = GeneratedColumn<String>(
    'api_key_url',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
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
  static const VerificationMeta _freeModelsCountMeta = const VerificationMeta(
    'freeModelsCount',
  );
  @override
  late final GeneratedColumn<int> freeModelsCount = GeneratedColumn<int>(
    'free_models_count',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _verifiedProtocolsMeta = const VerificationMeta(
    'verifiedProtocols',
  );
  @override
  late final GeneratedColumn<String> verifiedProtocols =
      GeneratedColumn<String>(
        'verified_protocols',
        aliasedName,
        false,
        type: DriftSqlType.string,
        requiredDuringInsert: true,
      );
  @override
  List<GeneratedColumn> get $columns => [
    slug,
    name,
    baseUrl,
    apiKeyUrl,
    status,
    freeModelsCount,
    verifiedProtocols,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'providers';
  @override
  VerificationContext validateIntegrity(
    Insertable<Provider> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('slug')) {
      context.handle(
        _slugMeta,
        slug.isAcceptableOrUnknown(data['slug']!, _slugMeta),
      );
    } else if (isInserting) {
      context.missing(_slugMeta);
    }
    if (data.containsKey('name')) {
      context.handle(
        _nameMeta,
        name.isAcceptableOrUnknown(data['name']!, _nameMeta),
      );
    } else if (isInserting) {
      context.missing(_nameMeta);
    }
    if (data.containsKey('base_url')) {
      context.handle(
        _baseUrlMeta,
        baseUrl.isAcceptableOrUnknown(data['base_url']!, _baseUrlMeta),
      );
    }
    if (data.containsKey('api_key_url')) {
      context.handle(
        _apiKeyUrlMeta,
        apiKeyUrl.isAcceptableOrUnknown(data['api_key_url']!, _apiKeyUrlMeta),
      );
    }
    if (data.containsKey('status')) {
      context.handle(
        _statusMeta,
        status.isAcceptableOrUnknown(data['status']!, _statusMeta),
      );
    } else if (isInserting) {
      context.missing(_statusMeta);
    }
    if (data.containsKey('free_models_count')) {
      context.handle(
        _freeModelsCountMeta,
        freeModelsCount.isAcceptableOrUnknown(
          data['free_models_count']!,
          _freeModelsCountMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_freeModelsCountMeta);
    }
    if (data.containsKey('verified_protocols')) {
      context.handle(
        _verifiedProtocolsMeta,
        verifiedProtocols.isAcceptableOrUnknown(
          data['verified_protocols']!,
          _verifiedProtocolsMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_verifiedProtocolsMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {slug};
  @override
  Provider map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return Provider(
      slug: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}slug'],
      )!,
      name: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}name'],
      )!,
      baseUrl: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}base_url'],
      ),
      apiKeyUrl: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}api_key_url'],
      ),
      status: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}status'],
      )!,
      freeModelsCount: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}free_models_count'],
      )!,
      verifiedProtocols: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}verified_protocols'],
      )!,
    );
  }

  @override
  $ProvidersTable createAlias(String alias) {
    return $ProvidersTable(attachedDatabase, alias);
  }
}

class Provider extends DataClass implements Insertable<Provider> {
  final String slug;
  final String name;
  final String? baseUrl;
  final String? apiKeyUrl;
  final String status;
  final int freeModelsCount;
  final String verifiedProtocols;
  const Provider({
    required this.slug,
    required this.name,
    this.baseUrl,
    this.apiKeyUrl,
    required this.status,
    required this.freeModelsCount,
    required this.verifiedProtocols,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['slug'] = Variable<String>(slug);
    map['name'] = Variable<String>(name);
    if (!nullToAbsent || baseUrl != null) {
      map['base_url'] = Variable<String>(baseUrl);
    }
    if (!nullToAbsent || apiKeyUrl != null) {
      map['api_key_url'] = Variable<String>(apiKeyUrl);
    }
    map['status'] = Variable<String>(status);
    map['free_models_count'] = Variable<int>(freeModelsCount);
    map['verified_protocols'] = Variable<String>(verifiedProtocols);
    return map;
  }

  ProvidersCompanion toCompanion(bool nullToAbsent) {
    return ProvidersCompanion(
      slug: Value(slug),
      name: Value(name),
      baseUrl: baseUrl == null && nullToAbsent
          ? const Value.absent()
          : Value(baseUrl),
      apiKeyUrl: apiKeyUrl == null && nullToAbsent
          ? const Value.absent()
          : Value(apiKeyUrl),
      status: Value(status),
      freeModelsCount: Value(freeModelsCount),
      verifiedProtocols: Value(verifiedProtocols),
    );
  }

  factory Provider.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return Provider(
      slug: serializer.fromJson<String>(json['slug']),
      name: serializer.fromJson<String>(json['name']),
      baseUrl: serializer.fromJson<String?>(json['baseUrl']),
      apiKeyUrl: serializer.fromJson<String?>(json['apiKeyUrl']),
      status: serializer.fromJson<String>(json['status']),
      freeModelsCount: serializer.fromJson<int>(json['freeModelsCount']),
      verifiedProtocols: serializer.fromJson<String>(json['verifiedProtocols']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'slug': serializer.toJson<String>(slug),
      'name': serializer.toJson<String>(name),
      'baseUrl': serializer.toJson<String?>(baseUrl),
      'apiKeyUrl': serializer.toJson<String?>(apiKeyUrl),
      'status': serializer.toJson<String>(status),
      'freeModelsCount': serializer.toJson<int>(freeModelsCount),
      'verifiedProtocols': serializer.toJson<String>(verifiedProtocols),
    };
  }

  Provider copyWith({
    String? slug,
    String? name,
    Value<String?> baseUrl = const Value.absent(),
    Value<String?> apiKeyUrl = const Value.absent(),
    String? status,
    int? freeModelsCount,
    String? verifiedProtocols,
  }) => Provider(
    slug: slug ?? this.slug,
    name: name ?? this.name,
    baseUrl: baseUrl.present ? baseUrl.value : this.baseUrl,
    apiKeyUrl: apiKeyUrl.present ? apiKeyUrl.value : this.apiKeyUrl,
    status: status ?? this.status,
    freeModelsCount: freeModelsCount ?? this.freeModelsCount,
    verifiedProtocols: verifiedProtocols ?? this.verifiedProtocols,
  );
  Provider copyWithCompanion(ProvidersCompanion data) {
    return Provider(
      slug: data.slug.present ? data.slug.value : this.slug,
      name: data.name.present ? data.name.value : this.name,
      baseUrl: data.baseUrl.present ? data.baseUrl.value : this.baseUrl,
      apiKeyUrl: data.apiKeyUrl.present ? data.apiKeyUrl.value : this.apiKeyUrl,
      status: data.status.present ? data.status.value : this.status,
      freeModelsCount: data.freeModelsCount.present
          ? data.freeModelsCount.value
          : this.freeModelsCount,
      verifiedProtocols: data.verifiedProtocols.present
          ? data.verifiedProtocols.value
          : this.verifiedProtocols,
    );
  }

  @override
  String toString() {
    return (StringBuffer('Provider(')
          ..write('slug: $slug, ')
          ..write('name: $name, ')
          ..write('baseUrl: $baseUrl, ')
          ..write('apiKeyUrl: $apiKeyUrl, ')
          ..write('status: $status, ')
          ..write('freeModelsCount: $freeModelsCount, ')
          ..write('verifiedProtocols: $verifiedProtocols')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    slug,
    name,
    baseUrl,
    apiKeyUrl,
    status,
    freeModelsCount,
    verifiedProtocols,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is Provider &&
          other.slug == this.slug &&
          other.name == this.name &&
          other.baseUrl == this.baseUrl &&
          other.apiKeyUrl == this.apiKeyUrl &&
          other.status == this.status &&
          other.freeModelsCount == this.freeModelsCount &&
          other.verifiedProtocols == this.verifiedProtocols);
}

class ProvidersCompanion extends UpdateCompanion<Provider> {
  final Value<String> slug;
  final Value<String> name;
  final Value<String?> baseUrl;
  final Value<String?> apiKeyUrl;
  final Value<String> status;
  final Value<int> freeModelsCount;
  final Value<String> verifiedProtocols;
  final Value<int> rowid;
  const ProvidersCompanion({
    this.slug = const Value.absent(),
    this.name = const Value.absent(),
    this.baseUrl = const Value.absent(),
    this.apiKeyUrl = const Value.absent(),
    this.status = const Value.absent(),
    this.freeModelsCount = const Value.absent(),
    this.verifiedProtocols = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  ProvidersCompanion.insert({
    required String slug,
    required String name,
    this.baseUrl = const Value.absent(),
    this.apiKeyUrl = const Value.absent(),
    required String status,
    required int freeModelsCount,
    required String verifiedProtocols,
    this.rowid = const Value.absent(),
  }) : slug = Value(slug),
       name = Value(name),
       status = Value(status),
       freeModelsCount = Value(freeModelsCount),
       verifiedProtocols = Value(verifiedProtocols);
  static Insertable<Provider> custom({
    Expression<String>? slug,
    Expression<String>? name,
    Expression<String>? baseUrl,
    Expression<String>? apiKeyUrl,
    Expression<String>? status,
    Expression<int>? freeModelsCount,
    Expression<String>? verifiedProtocols,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (slug != null) 'slug': slug,
      if (name != null) 'name': name,
      if (baseUrl != null) 'base_url': baseUrl,
      if (apiKeyUrl != null) 'api_key_url': apiKeyUrl,
      if (status != null) 'status': status,
      if (freeModelsCount != null) 'free_models_count': freeModelsCount,
      if (verifiedProtocols != null) 'verified_protocols': verifiedProtocols,
      if (rowid != null) 'rowid': rowid,
    });
  }

  ProvidersCompanion copyWith({
    Value<String>? slug,
    Value<String>? name,
    Value<String?>? baseUrl,
    Value<String?>? apiKeyUrl,
    Value<String>? status,
    Value<int>? freeModelsCount,
    Value<String>? verifiedProtocols,
    Value<int>? rowid,
  }) {
    return ProvidersCompanion(
      slug: slug ?? this.slug,
      name: name ?? this.name,
      baseUrl: baseUrl ?? this.baseUrl,
      apiKeyUrl: apiKeyUrl ?? this.apiKeyUrl,
      status: status ?? this.status,
      freeModelsCount: freeModelsCount ?? this.freeModelsCount,
      verifiedProtocols: verifiedProtocols ?? this.verifiedProtocols,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (slug.present) {
      map['slug'] = Variable<String>(slug.value);
    }
    if (name.present) {
      map['name'] = Variable<String>(name.value);
    }
    if (baseUrl.present) {
      map['base_url'] = Variable<String>(baseUrl.value);
    }
    if (apiKeyUrl.present) {
      map['api_key_url'] = Variable<String>(apiKeyUrl.value);
    }
    if (status.present) {
      map['status'] = Variable<String>(status.value);
    }
    if (freeModelsCount.present) {
      map['free_models_count'] = Variable<int>(freeModelsCount.value);
    }
    if (verifiedProtocols.present) {
      map['verified_protocols'] = Variable<String>(verifiedProtocols.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('ProvidersCompanion(')
          ..write('slug: $slug, ')
          ..write('name: $name, ')
          ..write('baseUrl: $baseUrl, ')
          ..write('apiKeyUrl: $apiKeyUrl, ')
          ..write('status: $status, ')
          ..write('freeModelsCount: $freeModelsCount, ')
          ..write('verifiedProtocols: $verifiedProtocols, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $ModelsTable extends Models with TableInfo<$ModelsTable, ModelRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $ModelsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _rowIdMeta = const VerificationMeta('rowId');
  @override
  late final GeneratedColumn<String> rowId = GeneratedColumn<String>(
    'row_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _providerSlugMeta = const VerificationMeta(
    'providerSlug',
  );
  @override
  late final GeneratedColumn<String> providerSlug = GeneratedColumn<String>(
    'provider_slug',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _providerNameMeta = const VerificationMeta(
    'providerName',
  );
  @override
  late final GeneratedColumn<String> providerName = GeneratedColumn<String>(
    'provider_name',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _displayNameMeta = const VerificationMeta(
    'displayName',
  );
  @override
  late final GeneratedColumn<String> displayName = GeneratedColumn<String>(
    'display_name',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _detailPathMeta = const VerificationMeta(
    'detailPath',
  );
  @override
  late final GeneratedColumn<String> detailPath = GeneratedColumn<String>(
    'detail_path',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _scoreMeta = const VerificationMeta('score');
  @override
  late final GeneratedColumn<int> score = GeneratedColumn<int>(
    'score',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _contextTokensMeta = const VerificationMeta(
    'contextTokens',
  );
  @override
  late final GeneratedColumn<int> contextTokens = GeneratedColumn<int>(
    'context_tokens',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _modalitiesMeta = const VerificationMeta(
    'modalities',
  );
  @override
  late final GeneratedColumn<String> modalities = GeneratedColumn<String>(
    'modalities',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _rateLimitTextMeta = const VerificationMeta(
    'rateLimitText',
  );
  @override
  late final GeneratedColumn<String> rateLimitText = GeneratedColumn<String>(
    'rate_limit_text',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _noCreditCardMeta = const VerificationMeta(
    'noCreditCard',
  );
  @override
  late final GeneratedColumn<bool> noCreditCard = GeneratedColumn<bool>(
    'no_credit_card',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("no_credit_card" IN (0, 1))',
    ),
  );
  static const VerificationMeta _verifiedMeta = const VerificationMeta(
    'verified',
  );
  @override
  late final GeneratedColumn<bool> verified = GeneratedColumn<bool>(
    'verified',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("verified" IN (0, 1))',
    ),
  );
  static const VerificationMeta _freeMeta = const VerificationMeta('free');
  @override
  late final GeneratedColumn<bool> free = GeneratedColumn<bool>(
    'free',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("free" IN (0, 1))',
    ),
  );
  static const VerificationMeta _releasedAtMeta = const VerificationMeta(
    'releasedAt',
  );
  @override
  late final GeneratedColumn<DateTime> releasedAt = GeneratedColumn<DateTime>(
    'released_at',
    aliasedName,
    true,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _statusTextMeta = const VerificationMeta(
    'statusText',
  );
  @override
  late final GeneratedColumn<String> statusText = GeneratedColumn<String>(
    'status_text',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    rowId,
    providerSlug,
    providerName,
    displayName,
    detailPath,
    score,
    contextTokens,
    modalities,
    rateLimitText,
    noCreditCard,
    verified,
    free,
    releasedAt,
    statusText,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'models';
  @override
  VerificationContext validateIntegrity(
    Insertable<ModelRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('row_id')) {
      context.handle(
        _rowIdMeta,
        rowId.isAcceptableOrUnknown(data['row_id']!, _rowIdMeta),
      );
    } else if (isInserting) {
      context.missing(_rowIdMeta);
    }
    if (data.containsKey('provider_slug')) {
      context.handle(
        _providerSlugMeta,
        providerSlug.isAcceptableOrUnknown(
          data['provider_slug']!,
          _providerSlugMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_providerSlugMeta);
    }
    if (data.containsKey('provider_name')) {
      context.handle(
        _providerNameMeta,
        providerName.isAcceptableOrUnknown(
          data['provider_name']!,
          _providerNameMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_providerNameMeta);
    }
    if (data.containsKey('display_name')) {
      context.handle(
        _displayNameMeta,
        displayName.isAcceptableOrUnknown(
          data['display_name']!,
          _displayNameMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_displayNameMeta);
    }
    if (data.containsKey('detail_path')) {
      context.handle(
        _detailPathMeta,
        detailPath.isAcceptableOrUnknown(data['detail_path']!, _detailPathMeta),
      );
    } else if (isInserting) {
      context.missing(_detailPathMeta);
    }
    if (data.containsKey('score')) {
      context.handle(
        _scoreMeta,
        score.isAcceptableOrUnknown(data['score']!, _scoreMeta),
      );
    }
    if (data.containsKey('context_tokens')) {
      context.handle(
        _contextTokensMeta,
        contextTokens.isAcceptableOrUnknown(
          data['context_tokens']!,
          _contextTokensMeta,
        ),
      );
    }
    if (data.containsKey('modalities')) {
      context.handle(
        _modalitiesMeta,
        modalities.isAcceptableOrUnknown(data['modalities']!, _modalitiesMeta),
      );
    } else if (isInserting) {
      context.missing(_modalitiesMeta);
    }
    if (data.containsKey('rate_limit_text')) {
      context.handle(
        _rateLimitTextMeta,
        rateLimitText.isAcceptableOrUnknown(
          data['rate_limit_text']!,
          _rateLimitTextMeta,
        ),
      );
    }
    if (data.containsKey('no_credit_card')) {
      context.handle(
        _noCreditCardMeta,
        noCreditCard.isAcceptableOrUnknown(
          data['no_credit_card']!,
          _noCreditCardMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_noCreditCardMeta);
    }
    if (data.containsKey('verified')) {
      context.handle(
        _verifiedMeta,
        verified.isAcceptableOrUnknown(data['verified']!, _verifiedMeta),
      );
    } else if (isInserting) {
      context.missing(_verifiedMeta);
    }
    if (data.containsKey('free')) {
      context.handle(
        _freeMeta,
        free.isAcceptableOrUnknown(data['free']!, _freeMeta),
      );
    } else if (isInserting) {
      context.missing(_freeMeta);
    }
    if (data.containsKey('released_at')) {
      context.handle(
        _releasedAtMeta,
        releasedAt.isAcceptableOrUnknown(data['released_at']!, _releasedAtMeta),
      );
    }
    if (data.containsKey('status_text')) {
      context.handle(
        _statusTextMeta,
        statusText.isAcceptableOrUnknown(data['status_text']!, _statusTextMeta),
      );
    } else if (isInserting) {
      context.missing(_statusTextMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {rowId};
  @override
  ModelRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return ModelRow(
      rowId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}row_id'],
      )!,
      providerSlug: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}provider_slug'],
      )!,
      providerName: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}provider_name'],
      )!,
      displayName: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}display_name'],
      )!,
      detailPath: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}detail_path'],
      )!,
      score: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}score'],
      ),
      contextTokens: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}context_tokens'],
      ),
      modalities: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}modalities'],
      )!,
      rateLimitText: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}rate_limit_text'],
      ),
      noCreditCard: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}no_credit_card'],
      )!,
      verified: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}verified'],
      )!,
      free: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}free'],
      )!,
      releasedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}released_at'],
      ),
      statusText: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}status_text'],
      )!,
    );
  }

  @override
  $ModelsTable createAlias(String alias) {
    return $ModelsTable(attachedDatabase, alias);
  }
}

class ModelRow extends DataClass implements Insertable<ModelRow> {
  final String rowId;
  final String providerSlug;
  final String providerName;
  final String displayName;
  final String detailPath;
  final int? score;
  final int? contextTokens;
  final String modalities;
  final String? rateLimitText;
  final bool noCreditCard;
  final bool verified;
  final bool free;
  final DateTime? releasedAt;
  final String statusText;
  const ModelRow({
    required this.rowId,
    required this.providerSlug,
    required this.providerName,
    required this.displayName,
    required this.detailPath,
    this.score,
    this.contextTokens,
    required this.modalities,
    this.rateLimitText,
    required this.noCreditCard,
    required this.verified,
    required this.free,
    this.releasedAt,
    required this.statusText,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['row_id'] = Variable<String>(rowId);
    map['provider_slug'] = Variable<String>(providerSlug);
    map['provider_name'] = Variable<String>(providerName);
    map['display_name'] = Variable<String>(displayName);
    map['detail_path'] = Variable<String>(detailPath);
    if (!nullToAbsent || score != null) {
      map['score'] = Variable<int>(score);
    }
    if (!nullToAbsent || contextTokens != null) {
      map['context_tokens'] = Variable<int>(contextTokens);
    }
    map['modalities'] = Variable<String>(modalities);
    if (!nullToAbsent || rateLimitText != null) {
      map['rate_limit_text'] = Variable<String>(rateLimitText);
    }
    map['no_credit_card'] = Variable<bool>(noCreditCard);
    map['verified'] = Variable<bool>(verified);
    map['free'] = Variable<bool>(free);
    if (!nullToAbsent || releasedAt != null) {
      map['released_at'] = Variable<DateTime>(releasedAt);
    }
    map['status_text'] = Variable<String>(statusText);
    return map;
  }

  ModelsCompanion toCompanion(bool nullToAbsent) {
    return ModelsCompanion(
      rowId: Value(rowId),
      providerSlug: Value(providerSlug),
      providerName: Value(providerName),
      displayName: Value(displayName),
      detailPath: Value(detailPath),
      score: score == null && nullToAbsent
          ? const Value.absent()
          : Value(score),
      contextTokens: contextTokens == null && nullToAbsent
          ? const Value.absent()
          : Value(contextTokens),
      modalities: Value(modalities),
      rateLimitText: rateLimitText == null && nullToAbsent
          ? const Value.absent()
          : Value(rateLimitText),
      noCreditCard: Value(noCreditCard),
      verified: Value(verified),
      free: Value(free),
      releasedAt: releasedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(releasedAt),
      statusText: Value(statusText),
    );
  }

  factory ModelRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return ModelRow(
      rowId: serializer.fromJson<String>(json['rowId']),
      providerSlug: serializer.fromJson<String>(json['providerSlug']),
      providerName: serializer.fromJson<String>(json['providerName']),
      displayName: serializer.fromJson<String>(json['displayName']),
      detailPath: serializer.fromJson<String>(json['detailPath']),
      score: serializer.fromJson<int?>(json['score']),
      contextTokens: serializer.fromJson<int?>(json['contextTokens']),
      modalities: serializer.fromJson<String>(json['modalities']),
      rateLimitText: serializer.fromJson<String?>(json['rateLimitText']),
      noCreditCard: serializer.fromJson<bool>(json['noCreditCard']),
      verified: serializer.fromJson<bool>(json['verified']),
      free: serializer.fromJson<bool>(json['free']),
      releasedAt: serializer.fromJson<DateTime?>(json['releasedAt']),
      statusText: serializer.fromJson<String>(json['statusText']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'rowId': serializer.toJson<String>(rowId),
      'providerSlug': serializer.toJson<String>(providerSlug),
      'providerName': serializer.toJson<String>(providerName),
      'displayName': serializer.toJson<String>(displayName),
      'detailPath': serializer.toJson<String>(detailPath),
      'score': serializer.toJson<int?>(score),
      'contextTokens': serializer.toJson<int?>(contextTokens),
      'modalities': serializer.toJson<String>(modalities),
      'rateLimitText': serializer.toJson<String?>(rateLimitText),
      'noCreditCard': serializer.toJson<bool>(noCreditCard),
      'verified': serializer.toJson<bool>(verified),
      'free': serializer.toJson<bool>(free),
      'releasedAt': serializer.toJson<DateTime?>(releasedAt),
      'statusText': serializer.toJson<String>(statusText),
    };
  }

  ModelRow copyWith({
    String? rowId,
    String? providerSlug,
    String? providerName,
    String? displayName,
    String? detailPath,
    Value<int?> score = const Value.absent(),
    Value<int?> contextTokens = const Value.absent(),
    String? modalities,
    Value<String?> rateLimitText = const Value.absent(),
    bool? noCreditCard,
    bool? verified,
    bool? free,
    Value<DateTime?> releasedAt = const Value.absent(),
    String? statusText,
  }) => ModelRow(
    rowId: rowId ?? this.rowId,
    providerSlug: providerSlug ?? this.providerSlug,
    providerName: providerName ?? this.providerName,
    displayName: displayName ?? this.displayName,
    detailPath: detailPath ?? this.detailPath,
    score: score.present ? score.value : this.score,
    contextTokens: contextTokens.present
        ? contextTokens.value
        : this.contextTokens,
    modalities: modalities ?? this.modalities,
    rateLimitText: rateLimitText.present
        ? rateLimitText.value
        : this.rateLimitText,
    noCreditCard: noCreditCard ?? this.noCreditCard,
    verified: verified ?? this.verified,
    free: free ?? this.free,
    releasedAt: releasedAt.present ? releasedAt.value : this.releasedAt,
    statusText: statusText ?? this.statusText,
  );
  ModelRow copyWithCompanion(ModelsCompanion data) {
    return ModelRow(
      rowId: data.rowId.present ? data.rowId.value : this.rowId,
      providerSlug: data.providerSlug.present
          ? data.providerSlug.value
          : this.providerSlug,
      providerName: data.providerName.present
          ? data.providerName.value
          : this.providerName,
      displayName: data.displayName.present
          ? data.displayName.value
          : this.displayName,
      detailPath: data.detailPath.present
          ? data.detailPath.value
          : this.detailPath,
      score: data.score.present ? data.score.value : this.score,
      contextTokens: data.contextTokens.present
          ? data.contextTokens.value
          : this.contextTokens,
      modalities: data.modalities.present
          ? data.modalities.value
          : this.modalities,
      rateLimitText: data.rateLimitText.present
          ? data.rateLimitText.value
          : this.rateLimitText,
      noCreditCard: data.noCreditCard.present
          ? data.noCreditCard.value
          : this.noCreditCard,
      verified: data.verified.present ? data.verified.value : this.verified,
      free: data.free.present ? data.free.value : this.free,
      releasedAt: data.releasedAt.present
          ? data.releasedAt.value
          : this.releasedAt,
      statusText: data.statusText.present
          ? data.statusText.value
          : this.statusText,
    );
  }

  @override
  String toString() {
    return (StringBuffer('ModelRow(')
          ..write('rowId: $rowId, ')
          ..write('providerSlug: $providerSlug, ')
          ..write('providerName: $providerName, ')
          ..write('displayName: $displayName, ')
          ..write('detailPath: $detailPath, ')
          ..write('score: $score, ')
          ..write('contextTokens: $contextTokens, ')
          ..write('modalities: $modalities, ')
          ..write('rateLimitText: $rateLimitText, ')
          ..write('noCreditCard: $noCreditCard, ')
          ..write('verified: $verified, ')
          ..write('free: $free, ')
          ..write('releasedAt: $releasedAt, ')
          ..write('statusText: $statusText')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    rowId,
    providerSlug,
    providerName,
    displayName,
    detailPath,
    score,
    contextTokens,
    modalities,
    rateLimitText,
    noCreditCard,
    verified,
    free,
    releasedAt,
    statusText,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is ModelRow &&
          other.rowId == this.rowId &&
          other.providerSlug == this.providerSlug &&
          other.providerName == this.providerName &&
          other.displayName == this.displayName &&
          other.detailPath == this.detailPath &&
          other.score == this.score &&
          other.contextTokens == this.contextTokens &&
          other.modalities == this.modalities &&
          other.rateLimitText == this.rateLimitText &&
          other.noCreditCard == this.noCreditCard &&
          other.verified == this.verified &&
          other.free == this.free &&
          other.releasedAt == this.releasedAt &&
          other.statusText == this.statusText);
}

class ModelsCompanion extends UpdateCompanion<ModelRow> {
  final Value<String> rowId;
  final Value<String> providerSlug;
  final Value<String> providerName;
  final Value<String> displayName;
  final Value<String> detailPath;
  final Value<int?> score;
  final Value<int?> contextTokens;
  final Value<String> modalities;
  final Value<String?> rateLimitText;
  final Value<bool> noCreditCard;
  final Value<bool> verified;
  final Value<bool> free;
  final Value<DateTime?> releasedAt;
  final Value<String> statusText;
  final Value<int> rowid;
  const ModelsCompanion({
    this.rowId = const Value.absent(),
    this.providerSlug = const Value.absent(),
    this.providerName = const Value.absent(),
    this.displayName = const Value.absent(),
    this.detailPath = const Value.absent(),
    this.score = const Value.absent(),
    this.contextTokens = const Value.absent(),
    this.modalities = const Value.absent(),
    this.rateLimitText = const Value.absent(),
    this.noCreditCard = const Value.absent(),
    this.verified = const Value.absent(),
    this.free = const Value.absent(),
    this.releasedAt = const Value.absent(),
    this.statusText = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  ModelsCompanion.insert({
    required String rowId,
    required String providerSlug,
    required String providerName,
    required String displayName,
    required String detailPath,
    this.score = const Value.absent(),
    this.contextTokens = const Value.absent(),
    required String modalities,
    this.rateLimitText = const Value.absent(),
    required bool noCreditCard,
    required bool verified,
    required bool free,
    this.releasedAt = const Value.absent(),
    required String statusText,
    this.rowid = const Value.absent(),
  }) : rowId = Value(rowId),
       providerSlug = Value(providerSlug),
       providerName = Value(providerName),
       displayName = Value(displayName),
       detailPath = Value(detailPath),
       modalities = Value(modalities),
       noCreditCard = Value(noCreditCard),
       verified = Value(verified),
       free = Value(free),
       statusText = Value(statusText);
  static Insertable<ModelRow> custom({
    Expression<String>? rowId,
    Expression<String>? providerSlug,
    Expression<String>? providerName,
    Expression<String>? displayName,
    Expression<String>? detailPath,
    Expression<int>? score,
    Expression<int>? contextTokens,
    Expression<String>? modalities,
    Expression<String>? rateLimitText,
    Expression<bool>? noCreditCard,
    Expression<bool>? verified,
    Expression<bool>? free,
    Expression<DateTime>? releasedAt,
    Expression<String>? statusText,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (rowId != null) 'row_id': rowId,
      if (providerSlug != null) 'provider_slug': providerSlug,
      if (providerName != null) 'provider_name': providerName,
      if (displayName != null) 'display_name': displayName,
      if (detailPath != null) 'detail_path': detailPath,
      if (score != null) 'score': score,
      if (contextTokens != null) 'context_tokens': contextTokens,
      if (modalities != null) 'modalities': modalities,
      if (rateLimitText != null) 'rate_limit_text': rateLimitText,
      if (noCreditCard != null) 'no_credit_card': noCreditCard,
      if (verified != null) 'verified': verified,
      if (free != null) 'free': free,
      if (releasedAt != null) 'released_at': releasedAt,
      if (statusText != null) 'status_text': statusText,
      if (rowid != null) 'rowid': rowid,
    });
  }

  ModelsCompanion copyWith({
    Value<String>? rowId,
    Value<String>? providerSlug,
    Value<String>? providerName,
    Value<String>? displayName,
    Value<String>? detailPath,
    Value<int?>? score,
    Value<int?>? contextTokens,
    Value<String>? modalities,
    Value<String?>? rateLimitText,
    Value<bool>? noCreditCard,
    Value<bool>? verified,
    Value<bool>? free,
    Value<DateTime?>? releasedAt,
    Value<String>? statusText,
    Value<int>? rowid,
  }) {
    return ModelsCompanion(
      rowId: rowId ?? this.rowId,
      providerSlug: providerSlug ?? this.providerSlug,
      providerName: providerName ?? this.providerName,
      displayName: displayName ?? this.displayName,
      detailPath: detailPath ?? this.detailPath,
      score: score ?? this.score,
      contextTokens: contextTokens ?? this.contextTokens,
      modalities: modalities ?? this.modalities,
      rateLimitText: rateLimitText ?? this.rateLimitText,
      noCreditCard: noCreditCard ?? this.noCreditCard,
      verified: verified ?? this.verified,
      free: free ?? this.free,
      releasedAt: releasedAt ?? this.releasedAt,
      statusText: statusText ?? this.statusText,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (rowId.present) {
      map['row_id'] = Variable<String>(rowId.value);
    }
    if (providerSlug.present) {
      map['provider_slug'] = Variable<String>(providerSlug.value);
    }
    if (providerName.present) {
      map['provider_name'] = Variable<String>(providerName.value);
    }
    if (displayName.present) {
      map['display_name'] = Variable<String>(displayName.value);
    }
    if (detailPath.present) {
      map['detail_path'] = Variable<String>(detailPath.value);
    }
    if (score.present) {
      map['score'] = Variable<int>(score.value);
    }
    if (contextTokens.present) {
      map['context_tokens'] = Variable<int>(contextTokens.value);
    }
    if (modalities.present) {
      map['modalities'] = Variable<String>(modalities.value);
    }
    if (rateLimitText.present) {
      map['rate_limit_text'] = Variable<String>(rateLimitText.value);
    }
    if (noCreditCard.present) {
      map['no_credit_card'] = Variable<bool>(noCreditCard.value);
    }
    if (verified.present) {
      map['verified'] = Variable<bool>(verified.value);
    }
    if (free.present) {
      map['free'] = Variable<bool>(free.value);
    }
    if (releasedAt.present) {
      map['released_at'] = Variable<DateTime>(releasedAt.value);
    }
    if (statusText.present) {
      map['status_text'] = Variable<String>(statusText.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('ModelsCompanion(')
          ..write('rowId: $rowId, ')
          ..write('providerSlug: $providerSlug, ')
          ..write('providerName: $providerName, ')
          ..write('displayName: $displayName, ')
          ..write('detailPath: $detailPath, ')
          ..write('score: $score, ')
          ..write('contextTokens: $contextTokens, ')
          ..write('modalities: $modalities, ')
          ..write('rateLimitText: $rateLimitText, ')
          ..write('noCreditCard: $noCreditCard, ')
          ..write('verified: $verified, ')
          ..write('free: $free, ')
          ..write('releasedAt: $releasedAt, ')
          ..write('statusText: $statusText, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $ProbesTable extends Probes with TableInfo<$ProbesTable, ProbeRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $ProbesTable(this.attachedDatabase, [this._alias]);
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
  static const VerificationMeta _rowIdMeta = const VerificationMeta('rowId');
  @override
  late final GeneratedColumn<String> rowId = GeneratedColumn<String>(
    'row_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _okMeta = const VerificationMeta('ok');
  @override
  late final GeneratedColumn<bool> ok = GeneratedColumn<bool>(
    'ok',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("ok" IN (0, 1))',
    ),
  );
  static const VerificationMeta _messageMeta = const VerificationMeta(
    'message',
  );
  @override
  late final GeneratedColumn<String> message = GeneratedColumn<String>(
    'message',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _latencyMsMeta = const VerificationMeta(
    'latencyMs',
  );
  @override
  late final GeneratedColumn<int> latencyMs = GeneratedColumn<int>(
    'latency_ms',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _probedAtMeta = const VerificationMeta(
    'probedAt',
  );
  @override
  late final GeneratedColumn<DateTime> probedAt = GeneratedColumn<DateTime>(
    'probed_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _stageMeta = const VerificationMeta('stage');
  @override
  late final GeneratedColumn<String> stage = GeneratedColumn<String>(
    'stage',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _technicalDetailMeta = const VerificationMeta(
    'technicalDetail',
  );
  @override
  late final GeneratedColumn<String> technicalDetail = GeneratedColumn<String>(
    'technical_detail',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    rowId,
    ok,
    message,
    latencyMs,
    probedAt,
    stage,
    technicalDetail,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'probes';
  @override
  VerificationContext validateIntegrity(
    Insertable<ProbeRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('row_id')) {
      context.handle(
        _rowIdMeta,
        rowId.isAcceptableOrUnknown(data['row_id']!, _rowIdMeta),
      );
    } else if (isInserting) {
      context.missing(_rowIdMeta);
    }
    if (data.containsKey('ok')) {
      context.handle(_okMeta, ok.isAcceptableOrUnknown(data['ok']!, _okMeta));
    } else if (isInserting) {
      context.missing(_okMeta);
    }
    if (data.containsKey('message')) {
      context.handle(
        _messageMeta,
        message.isAcceptableOrUnknown(data['message']!, _messageMeta),
      );
    } else if (isInserting) {
      context.missing(_messageMeta);
    }
    if (data.containsKey('latency_ms')) {
      context.handle(
        _latencyMsMeta,
        latencyMs.isAcceptableOrUnknown(data['latency_ms']!, _latencyMsMeta),
      );
    } else if (isInserting) {
      context.missing(_latencyMsMeta);
    }
    if (data.containsKey('probed_at')) {
      context.handle(
        _probedAtMeta,
        probedAt.isAcceptableOrUnknown(data['probed_at']!, _probedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_probedAtMeta);
    }
    if (data.containsKey('stage')) {
      context.handle(
        _stageMeta,
        stage.isAcceptableOrUnknown(data['stage']!, _stageMeta),
      );
    }
    if (data.containsKey('technical_detail')) {
      context.handle(
        _technicalDetailMeta,
        technicalDetail.isAcceptableOrUnknown(
          data['technical_detail']!,
          _technicalDetailMeta,
        ),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  ProbeRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return ProbeRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      rowId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}row_id'],
      )!,
      ok: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}ok'],
      )!,
      message: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}message'],
      )!,
      latencyMs: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}latency_ms'],
      )!,
      probedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}probed_at'],
      )!,
      stage: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}stage'],
      ),
      technicalDetail: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}technical_detail'],
      ),
    );
  }

  @override
  $ProbesTable createAlias(String alias) {
    return $ProbesTable(attachedDatabase, alias);
  }
}

class ProbeRow extends DataClass implements Insertable<ProbeRow> {
  final int id;
  final String rowId;
  final bool ok;
  final String message;
  final int latencyMs;
  final DateTime probedAt;

  /// Which probe stage produced the result, e.g. `request` or `response`.
  final String? stage;

  /// Redacted technical detail (response snippet or exception type).
  final String? technicalDetail;
  const ProbeRow({
    required this.id,
    required this.rowId,
    required this.ok,
    required this.message,
    required this.latencyMs,
    required this.probedAt,
    this.stage,
    this.technicalDetail,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['row_id'] = Variable<String>(rowId);
    map['ok'] = Variable<bool>(ok);
    map['message'] = Variable<String>(message);
    map['latency_ms'] = Variable<int>(latencyMs);
    map['probed_at'] = Variable<DateTime>(probedAt);
    if (!nullToAbsent || stage != null) {
      map['stage'] = Variable<String>(stage);
    }
    if (!nullToAbsent || technicalDetail != null) {
      map['technical_detail'] = Variable<String>(technicalDetail);
    }
    return map;
  }

  ProbesCompanion toCompanion(bool nullToAbsent) {
    return ProbesCompanion(
      id: Value(id),
      rowId: Value(rowId),
      ok: Value(ok),
      message: Value(message),
      latencyMs: Value(latencyMs),
      probedAt: Value(probedAt),
      stage: stage == null && nullToAbsent
          ? const Value.absent()
          : Value(stage),
      technicalDetail: technicalDetail == null && nullToAbsent
          ? const Value.absent()
          : Value(technicalDetail),
    );
  }

  factory ProbeRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return ProbeRow(
      id: serializer.fromJson<int>(json['id']),
      rowId: serializer.fromJson<String>(json['rowId']),
      ok: serializer.fromJson<bool>(json['ok']),
      message: serializer.fromJson<String>(json['message']),
      latencyMs: serializer.fromJson<int>(json['latencyMs']),
      probedAt: serializer.fromJson<DateTime>(json['probedAt']),
      stage: serializer.fromJson<String?>(json['stage']),
      technicalDetail: serializer.fromJson<String?>(json['technicalDetail']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'rowId': serializer.toJson<String>(rowId),
      'ok': serializer.toJson<bool>(ok),
      'message': serializer.toJson<String>(message),
      'latencyMs': serializer.toJson<int>(latencyMs),
      'probedAt': serializer.toJson<DateTime>(probedAt),
      'stage': serializer.toJson<String?>(stage),
      'technicalDetail': serializer.toJson<String?>(technicalDetail),
    };
  }

  ProbeRow copyWith({
    int? id,
    String? rowId,
    bool? ok,
    String? message,
    int? latencyMs,
    DateTime? probedAt,
    Value<String?> stage = const Value.absent(),
    Value<String?> technicalDetail = const Value.absent(),
  }) => ProbeRow(
    id: id ?? this.id,
    rowId: rowId ?? this.rowId,
    ok: ok ?? this.ok,
    message: message ?? this.message,
    latencyMs: latencyMs ?? this.latencyMs,
    probedAt: probedAt ?? this.probedAt,
    stage: stage.present ? stage.value : this.stage,
    technicalDetail: technicalDetail.present
        ? technicalDetail.value
        : this.technicalDetail,
  );
  ProbeRow copyWithCompanion(ProbesCompanion data) {
    return ProbeRow(
      id: data.id.present ? data.id.value : this.id,
      rowId: data.rowId.present ? data.rowId.value : this.rowId,
      ok: data.ok.present ? data.ok.value : this.ok,
      message: data.message.present ? data.message.value : this.message,
      latencyMs: data.latencyMs.present ? data.latencyMs.value : this.latencyMs,
      probedAt: data.probedAt.present ? data.probedAt.value : this.probedAt,
      stage: data.stage.present ? data.stage.value : this.stage,
      technicalDetail: data.technicalDetail.present
          ? data.technicalDetail.value
          : this.technicalDetail,
    );
  }

  @override
  String toString() {
    return (StringBuffer('ProbeRow(')
          ..write('id: $id, ')
          ..write('rowId: $rowId, ')
          ..write('ok: $ok, ')
          ..write('message: $message, ')
          ..write('latencyMs: $latencyMs, ')
          ..write('probedAt: $probedAt, ')
          ..write('stage: $stage, ')
          ..write('technicalDetail: $technicalDetail')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    rowId,
    ok,
    message,
    latencyMs,
    probedAt,
    stage,
    technicalDetail,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is ProbeRow &&
          other.id == this.id &&
          other.rowId == this.rowId &&
          other.ok == this.ok &&
          other.message == this.message &&
          other.latencyMs == this.latencyMs &&
          other.probedAt == this.probedAt &&
          other.stage == this.stage &&
          other.technicalDetail == this.technicalDetail);
}

class ProbesCompanion extends UpdateCompanion<ProbeRow> {
  final Value<int> id;
  final Value<String> rowId;
  final Value<bool> ok;
  final Value<String> message;
  final Value<int> latencyMs;
  final Value<DateTime> probedAt;
  final Value<String?> stage;
  final Value<String?> technicalDetail;
  const ProbesCompanion({
    this.id = const Value.absent(),
    this.rowId = const Value.absent(),
    this.ok = const Value.absent(),
    this.message = const Value.absent(),
    this.latencyMs = const Value.absent(),
    this.probedAt = const Value.absent(),
    this.stage = const Value.absent(),
    this.technicalDetail = const Value.absent(),
  });
  ProbesCompanion.insert({
    this.id = const Value.absent(),
    required String rowId,
    required bool ok,
    required String message,
    required int latencyMs,
    required DateTime probedAt,
    this.stage = const Value.absent(),
    this.technicalDetail = const Value.absent(),
  }) : rowId = Value(rowId),
       ok = Value(ok),
       message = Value(message),
       latencyMs = Value(latencyMs),
       probedAt = Value(probedAt);
  static Insertable<ProbeRow> custom({
    Expression<int>? id,
    Expression<String>? rowId,
    Expression<bool>? ok,
    Expression<String>? message,
    Expression<int>? latencyMs,
    Expression<DateTime>? probedAt,
    Expression<String>? stage,
    Expression<String>? technicalDetail,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (rowId != null) 'row_id': rowId,
      if (ok != null) 'ok': ok,
      if (message != null) 'message': message,
      if (latencyMs != null) 'latency_ms': latencyMs,
      if (probedAt != null) 'probed_at': probedAt,
      if (stage != null) 'stage': stage,
      if (technicalDetail != null) 'technical_detail': technicalDetail,
    });
  }

  ProbesCompanion copyWith({
    Value<int>? id,
    Value<String>? rowId,
    Value<bool>? ok,
    Value<String>? message,
    Value<int>? latencyMs,
    Value<DateTime>? probedAt,
    Value<String?>? stage,
    Value<String?>? technicalDetail,
  }) {
    return ProbesCompanion(
      id: id ?? this.id,
      rowId: rowId ?? this.rowId,
      ok: ok ?? this.ok,
      message: message ?? this.message,
      latencyMs: latencyMs ?? this.latencyMs,
      probedAt: probedAt ?? this.probedAt,
      stage: stage ?? this.stage,
      technicalDetail: technicalDetail ?? this.technicalDetail,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (rowId.present) {
      map['row_id'] = Variable<String>(rowId.value);
    }
    if (ok.present) {
      map['ok'] = Variable<bool>(ok.value);
    }
    if (message.present) {
      map['message'] = Variable<String>(message.value);
    }
    if (latencyMs.present) {
      map['latency_ms'] = Variable<int>(latencyMs.value);
    }
    if (probedAt.present) {
      map['probed_at'] = Variable<DateTime>(probedAt.value);
    }
    if (stage.present) {
      map['stage'] = Variable<String>(stage.value);
    }
    if (technicalDetail.present) {
      map['technical_detail'] = Variable<String>(technicalDetail.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('ProbesCompanion(')
          ..write('id: $id, ')
          ..write('rowId: $rowId, ')
          ..write('ok: $ok, ')
          ..write('message: $message, ')
          ..write('latencyMs: $latencyMs, ')
          ..write('probedAt: $probedAt, ')
          ..write('stage: $stage, ')
          ..write('technicalDetail: $technicalDetail')
          ..write(')'))
        .toString();
  }
}

class $MetaTable extends Meta with TableInfo<$MetaTable, MetaRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $MetaTable(this.attachedDatabase, [this._alias]);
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
  static const String $name = 'meta';
  @override
  VerificationContext validateIntegrity(
    Insertable<MetaRow> instance, {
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
  MetaRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return MetaRow(
      key: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}key'],
      )!,
      value: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}value'],
      )!,
    );
  }

  @override
  $MetaTable createAlias(String alias) {
    return $MetaTable(attachedDatabase, alias);
  }
}

class MetaRow extends DataClass implements Insertable<MetaRow> {
  final String key;
  final String value;
  const MetaRow({required this.key, required this.value});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['key'] = Variable<String>(key);
    map['value'] = Variable<String>(value);
    return map;
  }

  MetaCompanion toCompanion(bool nullToAbsent) {
    return MetaCompanion(key: Value(key), value: Value(value));
  }

  factory MetaRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return MetaRow(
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

  MetaRow copyWith({String? key, String? value}) =>
      MetaRow(key: key ?? this.key, value: value ?? this.value);
  MetaRow copyWithCompanion(MetaCompanion data) {
    return MetaRow(
      key: data.key.present ? data.key.value : this.key,
      value: data.value.present ? data.value.value : this.value,
    );
  }

  @override
  String toString() {
    return (StringBuffer('MetaRow(')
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
      (other is MetaRow && other.key == this.key && other.value == this.value);
}

class MetaCompanion extends UpdateCompanion<MetaRow> {
  final Value<String> key;
  final Value<String> value;
  final Value<int> rowid;
  const MetaCompanion({
    this.key = const Value.absent(),
    this.value = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  MetaCompanion.insert({
    required String key,
    required String value,
    this.rowid = const Value.absent(),
  }) : key = Value(key),
       value = Value(value);
  static Insertable<MetaRow> custom({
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

  MetaCompanion copyWith({
    Value<String>? key,
    Value<String>? value,
    Value<int>? rowid,
  }) {
    return MetaCompanion(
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
    return (StringBuffer('MetaCompanion(')
          ..write('key: $key, ')
          ..write('value: $value, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $ModelDetailsTable extends ModelDetails
    with TableInfo<$ModelDetailsTable, ModelDetailRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $ModelDetailsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _detailUrlMeta = const VerificationMeta(
    'detailUrl',
  );
  @override
  late final GeneratedColumn<String> detailUrl = GeneratedColumn<String>(
    'detail_url',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _modelIdMeta = const VerificationMeta(
    'modelId',
  );
  @override
  late final GeneratedColumn<String> modelId = GeneratedColumn<String>(
    'model_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _baseUrlMeta = const VerificationMeta(
    'baseUrl',
  );
  @override
  late final GeneratedColumn<String> baseUrl = GeneratedColumn<String>(
    'base_url',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _apiFormatMeta = const VerificationMeta(
    'apiFormat',
  );
  @override
  late final GeneratedColumn<String> apiFormat = GeneratedColumn<String>(
    'api_format',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _fetchedAtMeta = const VerificationMeta(
    'fetchedAt',
  );
  @override
  late final GeneratedColumn<DateTime> fetchedAt = GeneratedColumn<DateTime>(
    'fetched_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    detailUrl,
    modelId,
    baseUrl,
    apiFormat,
    fetchedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'model_details';
  @override
  VerificationContext validateIntegrity(
    Insertable<ModelDetailRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('detail_url')) {
      context.handle(
        _detailUrlMeta,
        detailUrl.isAcceptableOrUnknown(data['detail_url']!, _detailUrlMeta),
      );
    } else if (isInserting) {
      context.missing(_detailUrlMeta);
    }
    if (data.containsKey('model_id')) {
      context.handle(
        _modelIdMeta,
        modelId.isAcceptableOrUnknown(data['model_id']!, _modelIdMeta),
      );
    } else if (isInserting) {
      context.missing(_modelIdMeta);
    }
    if (data.containsKey('base_url')) {
      context.handle(
        _baseUrlMeta,
        baseUrl.isAcceptableOrUnknown(data['base_url']!, _baseUrlMeta),
      );
    } else if (isInserting) {
      context.missing(_baseUrlMeta);
    }
    if (data.containsKey('api_format')) {
      context.handle(
        _apiFormatMeta,
        apiFormat.isAcceptableOrUnknown(data['api_format']!, _apiFormatMeta),
      );
    } else if (isInserting) {
      context.missing(_apiFormatMeta);
    }
    if (data.containsKey('fetched_at')) {
      context.handle(
        _fetchedAtMeta,
        fetchedAt.isAcceptableOrUnknown(data['fetched_at']!, _fetchedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_fetchedAtMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {detailUrl};
  @override
  ModelDetailRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return ModelDetailRow(
      detailUrl: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}detail_url'],
      )!,
      modelId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}model_id'],
      )!,
      baseUrl: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}base_url'],
      )!,
      apiFormat: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}api_format'],
      )!,
      fetchedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}fetched_at'],
      )!,
    );
  }

  @override
  $ModelDetailsTable createAlias(String alias) {
    return $ModelDetailsTable(attachedDatabase, alias);
  }
}

class ModelDetailRow extends DataClass implements Insertable<ModelDetailRow> {
  final String detailUrl;
  final String modelId;
  final String baseUrl;
  final String apiFormat;
  final DateTime fetchedAt;
  const ModelDetailRow({
    required this.detailUrl,
    required this.modelId,
    required this.baseUrl,
    required this.apiFormat,
    required this.fetchedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['detail_url'] = Variable<String>(detailUrl);
    map['model_id'] = Variable<String>(modelId);
    map['base_url'] = Variable<String>(baseUrl);
    map['api_format'] = Variable<String>(apiFormat);
    map['fetched_at'] = Variable<DateTime>(fetchedAt);
    return map;
  }

  ModelDetailsCompanion toCompanion(bool nullToAbsent) {
    return ModelDetailsCompanion(
      detailUrl: Value(detailUrl),
      modelId: Value(modelId),
      baseUrl: Value(baseUrl),
      apiFormat: Value(apiFormat),
      fetchedAt: Value(fetchedAt),
    );
  }

  factory ModelDetailRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return ModelDetailRow(
      detailUrl: serializer.fromJson<String>(json['detailUrl']),
      modelId: serializer.fromJson<String>(json['modelId']),
      baseUrl: serializer.fromJson<String>(json['baseUrl']),
      apiFormat: serializer.fromJson<String>(json['apiFormat']),
      fetchedAt: serializer.fromJson<DateTime>(json['fetchedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'detailUrl': serializer.toJson<String>(detailUrl),
      'modelId': serializer.toJson<String>(modelId),
      'baseUrl': serializer.toJson<String>(baseUrl),
      'apiFormat': serializer.toJson<String>(apiFormat),
      'fetchedAt': serializer.toJson<DateTime>(fetchedAt),
    };
  }

  ModelDetailRow copyWith({
    String? detailUrl,
    String? modelId,
    String? baseUrl,
    String? apiFormat,
    DateTime? fetchedAt,
  }) => ModelDetailRow(
    detailUrl: detailUrl ?? this.detailUrl,
    modelId: modelId ?? this.modelId,
    baseUrl: baseUrl ?? this.baseUrl,
    apiFormat: apiFormat ?? this.apiFormat,
    fetchedAt: fetchedAt ?? this.fetchedAt,
  );
  ModelDetailRow copyWithCompanion(ModelDetailsCompanion data) {
    return ModelDetailRow(
      detailUrl: data.detailUrl.present ? data.detailUrl.value : this.detailUrl,
      modelId: data.modelId.present ? data.modelId.value : this.modelId,
      baseUrl: data.baseUrl.present ? data.baseUrl.value : this.baseUrl,
      apiFormat: data.apiFormat.present ? data.apiFormat.value : this.apiFormat,
      fetchedAt: data.fetchedAt.present ? data.fetchedAt.value : this.fetchedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('ModelDetailRow(')
          ..write('detailUrl: $detailUrl, ')
          ..write('modelId: $modelId, ')
          ..write('baseUrl: $baseUrl, ')
          ..write('apiFormat: $apiFormat, ')
          ..write('fetchedAt: $fetchedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode =>
      Object.hash(detailUrl, modelId, baseUrl, apiFormat, fetchedAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is ModelDetailRow &&
          other.detailUrl == this.detailUrl &&
          other.modelId == this.modelId &&
          other.baseUrl == this.baseUrl &&
          other.apiFormat == this.apiFormat &&
          other.fetchedAt == this.fetchedAt);
}

class ModelDetailsCompanion extends UpdateCompanion<ModelDetailRow> {
  final Value<String> detailUrl;
  final Value<String> modelId;
  final Value<String> baseUrl;
  final Value<String> apiFormat;
  final Value<DateTime> fetchedAt;
  final Value<int> rowid;
  const ModelDetailsCompanion({
    this.detailUrl = const Value.absent(),
    this.modelId = const Value.absent(),
    this.baseUrl = const Value.absent(),
    this.apiFormat = const Value.absent(),
    this.fetchedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  ModelDetailsCompanion.insert({
    required String detailUrl,
    required String modelId,
    required String baseUrl,
    required String apiFormat,
    required DateTime fetchedAt,
    this.rowid = const Value.absent(),
  }) : detailUrl = Value(detailUrl),
       modelId = Value(modelId),
       baseUrl = Value(baseUrl),
       apiFormat = Value(apiFormat),
       fetchedAt = Value(fetchedAt);
  static Insertable<ModelDetailRow> custom({
    Expression<String>? detailUrl,
    Expression<String>? modelId,
    Expression<String>? baseUrl,
    Expression<String>? apiFormat,
    Expression<DateTime>? fetchedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (detailUrl != null) 'detail_url': detailUrl,
      if (modelId != null) 'model_id': modelId,
      if (baseUrl != null) 'base_url': baseUrl,
      if (apiFormat != null) 'api_format': apiFormat,
      if (fetchedAt != null) 'fetched_at': fetchedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  ModelDetailsCompanion copyWith({
    Value<String>? detailUrl,
    Value<String>? modelId,
    Value<String>? baseUrl,
    Value<String>? apiFormat,
    Value<DateTime>? fetchedAt,
    Value<int>? rowid,
  }) {
    return ModelDetailsCompanion(
      detailUrl: detailUrl ?? this.detailUrl,
      modelId: modelId ?? this.modelId,
      baseUrl: baseUrl ?? this.baseUrl,
      apiFormat: apiFormat ?? this.apiFormat,
      fetchedAt: fetchedAt ?? this.fetchedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (detailUrl.present) {
      map['detail_url'] = Variable<String>(detailUrl.value);
    }
    if (modelId.present) {
      map['model_id'] = Variable<String>(modelId.value);
    }
    if (baseUrl.present) {
      map['base_url'] = Variable<String>(baseUrl.value);
    }
    if (apiFormat.present) {
      map['api_format'] = Variable<String>(apiFormat.value);
    }
    if (fetchedAt.present) {
      map['fetched_at'] = Variable<DateTime>(fetchedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('ModelDetailsCompanion(')
          ..write('detailUrl: $detailUrl, ')
          ..write('modelId: $modelId, ')
          ..write('baseUrl: $baseUrl, ')
          ..write('apiFormat: $apiFormat, ')
          ..write('fetchedAt: $fetchedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $FavoritesTable extends Favorites
    with TableInfo<$FavoritesTable, FavoriteRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $FavoritesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _rowIdMeta = const VerificationMeta('rowId');
  @override
  late final GeneratedColumn<String> rowId = GeneratedColumn<String>(
    'row_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _addedAtMeta = const VerificationMeta(
    'addedAt',
  );
  @override
  late final GeneratedColumn<DateTime> addedAt = GeneratedColumn<DateTime>(
    'added_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [rowId, addedAt];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'favorites';
  @override
  VerificationContext validateIntegrity(
    Insertable<FavoriteRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('row_id')) {
      context.handle(
        _rowIdMeta,
        rowId.isAcceptableOrUnknown(data['row_id']!, _rowIdMeta),
      );
    } else if (isInserting) {
      context.missing(_rowIdMeta);
    }
    if (data.containsKey('added_at')) {
      context.handle(
        _addedAtMeta,
        addedAt.isAcceptableOrUnknown(data['added_at']!, _addedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_addedAtMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {rowId};
  @override
  FavoriteRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return FavoriteRow(
      rowId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}row_id'],
      )!,
      addedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}added_at'],
      )!,
    );
  }

  @override
  $FavoritesTable createAlias(String alias) {
    return $FavoritesTable(attachedDatabase, alias);
  }
}

class FavoriteRow extends DataClass implements Insertable<FavoriteRow> {
  final String rowId;
  final DateTime addedAt;
  const FavoriteRow({required this.rowId, required this.addedAt});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['row_id'] = Variable<String>(rowId);
    map['added_at'] = Variable<DateTime>(addedAt);
    return map;
  }

  FavoritesCompanion toCompanion(bool nullToAbsent) {
    return FavoritesCompanion(rowId: Value(rowId), addedAt: Value(addedAt));
  }

  factory FavoriteRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return FavoriteRow(
      rowId: serializer.fromJson<String>(json['rowId']),
      addedAt: serializer.fromJson<DateTime>(json['addedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'rowId': serializer.toJson<String>(rowId),
      'addedAt': serializer.toJson<DateTime>(addedAt),
    };
  }

  FavoriteRow copyWith({String? rowId, DateTime? addedAt}) =>
      FavoriteRow(rowId: rowId ?? this.rowId, addedAt: addedAt ?? this.addedAt);
  FavoriteRow copyWithCompanion(FavoritesCompanion data) {
    return FavoriteRow(
      rowId: data.rowId.present ? data.rowId.value : this.rowId,
      addedAt: data.addedAt.present ? data.addedAt.value : this.addedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('FavoriteRow(')
          ..write('rowId: $rowId, ')
          ..write('addedAt: $addedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(rowId, addedAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is FavoriteRow &&
          other.rowId == this.rowId &&
          other.addedAt == this.addedAt);
}

class FavoritesCompanion extends UpdateCompanion<FavoriteRow> {
  final Value<String> rowId;
  final Value<DateTime> addedAt;
  final Value<int> rowid;
  const FavoritesCompanion({
    this.rowId = const Value.absent(),
    this.addedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  FavoritesCompanion.insert({
    required String rowId,
    required DateTime addedAt,
    this.rowid = const Value.absent(),
  }) : rowId = Value(rowId),
       addedAt = Value(addedAt);
  static Insertable<FavoriteRow> custom({
    Expression<String>? rowId,
    Expression<DateTime>? addedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (rowId != null) 'row_id': rowId,
      if (addedAt != null) 'added_at': addedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  FavoritesCompanion copyWith({
    Value<String>? rowId,
    Value<DateTime>? addedAt,
    Value<int>? rowid,
  }) {
    return FavoritesCompanion(
      rowId: rowId ?? this.rowId,
      addedAt: addedAt ?? this.addedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (rowId.present) {
      map['row_id'] = Variable<String>(rowId.value);
    }
    if (addedAt.present) {
      map['added_at'] = Variable<DateTime>(addedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('FavoritesCompanion(')
          ..write('rowId: $rowId, ')
          ..write('addedAt: $addedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $LiveModelsTable extends LiveModels
    with TableInfo<$LiveModelsTable, LiveModelRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $LiveModelsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _providerSlugMeta = const VerificationMeta(
    'providerSlug',
  );
  @override
  late final GeneratedColumn<String> providerSlug = GeneratedColumn<String>(
    'provider_slug',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _modelIdMeta = const VerificationMeta(
    'modelId',
  );
  @override
  late final GeneratedColumn<String> modelId = GeneratedColumn<String>(
    'model_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _okMeta = const VerificationMeta('ok');
  @override
  late final GeneratedColumn<bool> ok = GeneratedColumn<bool>(
    'ok',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("ok" IN (0, 1))',
    ),
  );
  static const VerificationMeta _latencyMsMeta = const VerificationMeta(
    'latencyMs',
  );
  @override
  late final GeneratedColumn<int> latencyMs = GeneratedColumn<int>(
    'latency_ms',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _probedAtMeta = const VerificationMeta(
    'probedAt',
  );
  @override
  late final GeneratedColumn<DateTime> probedAt = GeneratedColumn<DateTime>(
    'probed_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _codingRankMeta = const VerificationMeta(
    'codingRank',
  );
  @override
  late final GeneratedColumn<int> codingRank = GeneratedColumn<int>(
    'coding_rank',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _rankSourceMeta = const VerificationMeta(
    'rankSource',
  );
  @override
  late final GeneratedColumn<String> rankSource = GeneratedColumn<String>(
    'rank_source',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _pickOrderMeta = const VerificationMeta(
    'pickOrder',
  );
  @override
  late final GeneratedColumn<int> pickOrder = GeneratedColumn<int>(
    'pick_order',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [
    providerSlug,
    modelId,
    ok,
    latencyMs,
    probedAt,
    codingRank,
    rankSource,
    pickOrder,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'live_models';
  @override
  VerificationContext validateIntegrity(
    Insertable<LiveModelRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('provider_slug')) {
      context.handle(
        _providerSlugMeta,
        providerSlug.isAcceptableOrUnknown(
          data['provider_slug']!,
          _providerSlugMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_providerSlugMeta);
    }
    if (data.containsKey('model_id')) {
      context.handle(
        _modelIdMeta,
        modelId.isAcceptableOrUnknown(data['model_id']!, _modelIdMeta),
      );
    } else if (isInserting) {
      context.missing(_modelIdMeta);
    }
    if (data.containsKey('ok')) {
      context.handle(_okMeta, ok.isAcceptableOrUnknown(data['ok']!, _okMeta));
    } else if (isInserting) {
      context.missing(_okMeta);
    }
    if (data.containsKey('latency_ms')) {
      context.handle(
        _latencyMsMeta,
        latencyMs.isAcceptableOrUnknown(data['latency_ms']!, _latencyMsMeta),
      );
    } else if (isInserting) {
      context.missing(_latencyMsMeta);
    }
    if (data.containsKey('probed_at')) {
      context.handle(
        _probedAtMeta,
        probedAt.isAcceptableOrUnknown(data['probed_at']!, _probedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_probedAtMeta);
    }
    if (data.containsKey('coding_rank')) {
      context.handle(
        _codingRankMeta,
        codingRank.isAcceptableOrUnknown(data['coding_rank']!, _codingRankMeta),
      );
    } else if (isInserting) {
      context.missing(_codingRankMeta);
    }
    if (data.containsKey('rank_source')) {
      context.handle(
        _rankSourceMeta,
        rankSource.isAcceptableOrUnknown(data['rank_source']!, _rankSourceMeta),
      );
    } else if (isInserting) {
      context.missing(_rankSourceMeta);
    }
    if (data.containsKey('pick_order')) {
      context.handle(
        _pickOrderMeta,
        pickOrder.isAcceptableOrUnknown(data['pick_order']!, _pickOrderMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {providerSlug, modelId};
  @override
  LiveModelRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return LiveModelRow(
      providerSlug: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}provider_slug'],
      )!,
      modelId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}model_id'],
      )!,
      ok: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}ok'],
      )!,
      latencyMs: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}latency_ms'],
      )!,
      probedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}probed_at'],
      )!,
      codingRank: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}coding_rank'],
      )!,
      rankSource: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}rank_source'],
      )!,
      pickOrder: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}pick_order'],
      ),
    );
  }

  @override
  $LiveModelsTable createAlias(String alias) {
    return $LiveModelsTable(attachedDatabase, alias);
  }
}

class LiveModelRow extends DataClass implements Insertable<LiveModelRow> {
  final String providerSlug;
  final String modelId;
  final bool ok;
  final int latencyMs;
  final DateTime probedAt;
  final int codingRank;
  final String rankSource;

  /// Which position in the run this model was probed at, or `null`.
  ///
  /// The all-keys run probes one model at a time and stops on the first answer
  /// when the user asked for an auto-pick. Storing the order makes the pick
  /// survive the restart: the number the user saw on the live screen is the
  /// number the next run is compared against.
  final int? pickOrder;
  const LiveModelRow({
    required this.providerSlug,
    required this.modelId,
    required this.ok,
    required this.latencyMs,
    required this.probedAt,
    required this.codingRank,
    required this.rankSource,
    this.pickOrder,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['provider_slug'] = Variable<String>(providerSlug);
    map['model_id'] = Variable<String>(modelId);
    map['ok'] = Variable<bool>(ok);
    map['latency_ms'] = Variable<int>(latencyMs);
    map['probed_at'] = Variable<DateTime>(probedAt);
    map['coding_rank'] = Variable<int>(codingRank);
    map['rank_source'] = Variable<String>(rankSource);
    if (!nullToAbsent || pickOrder != null) {
      map['pick_order'] = Variable<int>(pickOrder);
    }
    return map;
  }

  LiveModelsCompanion toCompanion(bool nullToAbsent) {
    return LiveModelsCompanion(
      providerSlug: Value(providerSlug),
      modelId: Value(modelId),
      ok: Value(ok),
      latencyMs: Value(latencyMs),
      probedAt: Value(probedAt),
      codingRank: Value(codingRank),
      rankSource: Value(rankSource),
      pickOrder: pickOrder == null && nullToAbsent
          ? const Value.absent()
          : Value(pickOrder),
    );
  }

  factory LiveModelRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return LiveModelRow(
      providerSlug: serializer.fromJson<String>(json['providerSlug']),
      modelId: serializer.fromJson<String>(json['modelId']),
      ok: serializer.fromJson<bool>(json['ok']),
      latencyMs: serializer.fromJson<int>(json['latencyMs']),
      probedAt: serializer.fromJson<DateTime>(json['probedAt']),
      codingRank: serializer.fromJson<int>(json['codingRank']),
      rankSource: serializer.fromJson<String>(json['rankSource']),
      pickOrder: serializer.fromJson<int?>(json['pickOrder']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'providerSlug': serializer.toJson<String>(providerSlug),
      'modelId': serializer.toJson<String>(modelId),
      'ok': serializer.toJson<bool>(ok),
      'latencyMs': serializer.toJson<int>(latencyMs),
      'probedAt': serializer.toJson<DateTime>(probedAt),
      'codingRank': serializer.toJson<int>(codingRank),
      'rankSource': serializer.toJson<String>(rankSource),
      'pickOrder': serializer.toJson<int?>(pickOrder),
    };
  }

  LiveModelRow copyWith({
    String? providerSlug,
    String? modelId,
    bool? ok,
    int? latencyMs,
    DateTime? probedAt,
    int? codingRank,
    String? rankSource,
    Value<int?> pickOrder = const Value.absent(),
  }) => LiveModelRow(
    providerSlug: providerSlug ?? this.providerSlug,
    modelId: modelId ?? this.modelId,
    ok: ok ?? this.ok,
    latencyMs: latencyMs ?? this.latencyMs,
    probedAt: probedAt ?? this.probedAt,
    codingRank: codingRank ?? this.codingRank,
    rankSource: rankSource ?? this.rankSource,
    pickOrder: pickOrder.present ? pickOrder.value : this.pickOrder,
  );
  LiveModelRow copyWithCompanion(LiveModelsCompanion data) {
    return LiveModelRow(
      providerSlug: data.providerSlug.present
          ? data.providerSlug.value
          : this.providerSlug,
      modelId: data.modelId.present ? data.modelId.value : this.modelId,
      ok: data.ok.present ? data.ok.value : this.ok,
      latencyMs: data.latencyMs.present ? data.latencyMs.value : this.latencyMs,
      probedAt: data.probedAt.present ? data.probedAt.value : this.probedAt,
      codingRank: data.codingRank.present
          ? data.codingRank.value
          : this.codingRank,
      rankSource: data.rankSource.present
          ? data.rankSource.value
          : this.rankSource,
      pickOrder: data.pickOrder.present ? data.pickOrder.value : this.pickOrder,
    );
  }

  @override
  String toString() {
    return (StringBuffer('LiveModelRow(')
          ..write('providerSlug: $providerSlug, ')
          ..write('modelId: $modelId, ')
          ..write('ok: $ok, ')
          ..write('latencyMs: $latencyMs, ')
          ..write('probedAt: $probedAt, ')
          ..write('codingRank: $codingRank, ')
          ..write('rankSource: $rankSource, ')
          ..write('pickOrder: $pickOrder')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    providerSlug,
    modelId,
    ok,
    latencyMs,
    probedAt,
    codingRank,
    rankSource,
    pickOrder,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is LiveModelRow &&
          other.providerSlug == this.providerSlug &&
          other.modelId == this.modelId &&
          other.ok == this.ok &&
          other.latencyMs == this.latencyMs &&
          other.probedAt == this.probedAt &&
          other.codingRank == this.codingRank &&
          other.rankSource == this.rankSource &&
          other.pickOrder == this.pickOrder);
}

class LiveModelsCompanion extends UpdateCompanion<LiveModelRow> {
  final Value<String> providerSlug;
  final Value<String> modelId;
  final Value<bool> ok;
  final Value<int> latencyMs;
  final Value<DateTime> probedAt;
  final Value<int> codingRank;
  final Value<String> rankSource;
  final Value<int?> pickOrder;
  final Value<int> rowid;
  const LiveModelsCompanion({
    this.providerSlug = const Value.absent(),
    this.modelId = const Value.absent(),
    this.ok = const Value.absent(),
    this.latencyMs = const Value.absent(),
    this.probedAt = const Value.absent(),
    this.codingRank = const Value.absent(),
    this.rankSource = const Value.absent(),
    this.pickOrder = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  LiveModelsCompanion.insert({
    required String providerSlug,
    required String modelId,
    required bool ok,
    required int latencyMs,
    required DateTime probedAt,
    required int codingRank,
    required String rankSource,
    this.pickOrder = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : providerSlug = Value(providerSlug),
       modelId = Value(modelId),
       ok = Value(ok),
       latencyMs = Value(latencyMs),
       probedAt = Value(probedAt),
       codingRank = Value(codingRank),
       rankSource = Value(rankSource);
  static Insertable<LiveModelRow> custom({
    Expression<String>? providerSlug,
    Expression<String>? modelId,
    Expression<bool>? ok,
    Expression<int>? latencyMs,
    Expression<DateTime>? probedAt,
    Expression<int>? codingRank,
    Expression<String>? rankSource,
    Expression<int>? pickOrder,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (providerSlug != null) 'provider_slug': providerSlug,
      if (modelId != null) 'model_id': modelId,
      if (ok != null) 'ok': ok,
      if (latencyMs != null) 'latency_ms': latencyMs,
      if (probedAt != null) 'probed_at': probedAt,
      if (codingRank != null) 'coding_rank': codingRank,
      if (rankSource != null) 'rank_source': rankSource,
      if (pickOrder != null) 'pick_order': pickOrder,
      if (rowid != null) 'rowid': rowid,
    });
  }

  LiveModelsCompanion copyWith({
    Value<String>? providerSlug,
    Value<String>? modelId,
    Value<bool>? ok,
    Value<int>? latencyMs,
    Value<DateTime>? probedAt,
    Value<int>? codingRank,
    Value<String>? rankSource,
    Value<int?>? pickOrder,
    Value<int>? rowid,
  }) {
    return LiveModelsCompanion(
      providerSlug: providerSlug ?? this.providerSlug,
      modelId: modelId ?? this.modelId,
      ok: ok ?? this.ok,
      latencyMs: latencyMs ?? this.latencyMs,
      probedAt: probedAt ?? this.probedAt,
      codingRank: codingRank ?? this.codingRank,
      rankSource: rankSource ?? this.rankSource,
      pickOrder: pickOrder ?? this.pickOrder,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (providerSlug.present) {
      map['provider_slug'] = Variable<String>(providerSlug.value);
    }
    if (modelId.present) {
      map['model_id'] = Variable<String>(modelId.value);
    }
    if (ok.present) {
      map['ok'] = Variable<bool>(ok.value);
    }
    if (latencyMs.present) {
      map['latency_ms'] = Variable<int>(latencyMs.value);
    }
    if (probedAt.present) {
      map['probed_at'] = Variable<DateTime>(probedAt.value);
    }
    if (codingRank.present) {
      map['coding_rank'] = Variable<int>(codingRank.value);
    }
    if (rankSource.present) {
      map['rank_source'] = Variable<String>(rankSource.value);
    }
    if (pickOrder.present) {
      map['pick_order'] = Variable<int>(pickOrder.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('LiveModelsCompanion(')
          ..write('providerSlug: $providerSlug, ')
          ..write('modelId: $modelId, ')
          ..write('ok: $ok, ')
          ..write('latencyMs: $latencyMs, ')
          ..write('probedAt: $probedAt, ')
          ..write('codingRank: $codingRank, ')
          ..write('rankSource: $rankSource, ')
          ..write('pickOrder: $pickOrder, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $ProviderOverridesTable extends ProviderOverrides
    with TableInfo<$ProviderOverridesTable, ProviderOverrideRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $ProviderOverridesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _slugMeta = const VerificationMeta('slug');
  @override
  late final GeneratedColumn<String> slug = GeneratedColumn<String>(
    'slug',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _baseUrlMeta = const VerificationMeta(
    'baseUrl',
  );
  @override
  late final GeneratedColumn<String> baseUrl = GeneratedColumn<String>(
    'base_url',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [slug, baseUrl];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'provider_overrides';
  @override
  VerificationContext validateIntegrity(
    Insertable<ProviderOverrideRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('slug')) {
      context.handle(
        _slugMeta,
        slug.isAcceptableOrUnknown(data['slug']!, _slugMeta),
      );
    } else if (isInserting) {
      context.missing(_slugMeta);
    }
    if (data.containsKey('base_url')) {
      context.handle(
        _baseUrlMeta,
        baseUrl.isAcceptableOrUnknown(data['base_url']!, _baseUrlMeta),
      );
    } else if (isInserting) {
      context.missing(_baseUrlMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {slug};
  @override
  ProviderOverrideRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return ProviderOverrideRow(
      slug: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}slug'],
      )!,
      baseUrl: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}base_url'],
      )!,
    );
  }

  @override
  $ProviderOverridesTable createAlias(String alias) {
    return $ProviderOverridesTable(attachedDatabase, alias);
  }
}

class ProviderOverrideRow extends DataClass
    implements Insertable<ProviderOverrideRow> {
  final String slug;
  final String baseUrl;
  const ProviderOverrideRow({required this.slug, required this.baseUrl});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['slug'] = Variable<String>(slug);
    map['base_url'] = Variable<String>(baseUrl);
    return map;
  }

  ProviderOverridesCompanion toCompanion(bool nullToAbsent) {
    return ProviderOverridesCompanion(
      slug: Value(slug),
      baseUrl: Value(baseUrl),
    );
  }

  factory ProviderOverrideRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return ProviderOverrideRow(
      slug: serializer.fromJson<String>(json['slug']),
      baseUrl: serializer.fromJson<String>(json['baseUrl']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'slug': serializer.toJson<String>(slug),
      'baseUrl': serializer.toJson<String>(baseUrl),
    };
  }

  ProviderOverrideRow copyWith({String? slug, String? baseUrl}) =>
      ProviderOverrideRow(
        slug: slug ?? this.slug,
        baseUrl: baseUrl ?? this.baseUrl,
      );
  ProviderOverrideRow copyWithCompanion(ProviderOverridesCompanion data) {
    return ProviderOverrideRow(
      slug: data.slug.present ? data.slug.value : this.slug,
      baseUrl: data.baseUrl.present ? data.baseUrl.value : this.baseUrl,
    );
  }

  @override
  String toString() {
    return (StringBuffer('ProviderOverrideRow(')
          ..write('slug: $slug, ')
          ..write('baseUrl: $baseUrl')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(slug, baseUrl);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is ProviderOverrideRow &&
          other.slug == this.slug &&
          other.baseUrl == this.baseUrl);
}

class ProviderOverridesCompanion extends UpdateCompanion<ProviderOverrideRow> {
  final Value<String> slug;
  final Value<String> baseUrl;
  final Value<int> rowid;
  const ProviderOverridesCompanion({
    this.slug = const Value.absent(),
    this.baseUrl = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  ProviderOverridesCompanion.insert({
    required String slug,
    required String baseUrl,
    this.rowid = const Value.absent(),
  }) : slug = Value(slug),
       baseUrl = Value(baseUrl);
  static Insertable<ProviderOverrideRow> custom({
    Expression<String>? slug,
    Expression<String>? baseUrl,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (slug != null) 'slug': slug,
      if (baseUrl != null) 'base_url': baseUrl,
      if (rowid != null) 'rowid': rowid,
    });
  }

  ProviderOverridesCompanion copyWith({
    Value<String>? slug,
    Value<String>? baseUrl,
    Value<int>? rowid,
  }) {
    return ProviderOverridesCompanion(
      slug: slug ?? this.slug,
      baseUrl: baseUrl ?? this.baseUrl,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (slug.present) {
      map['slug'] = Variable<String>(slug.value);
    }
    if (baseUrl.present) {
      map['base_url'] = Variable<String>(baseUrl.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('ProviderOverridesCompanion(')
          ..write('slug: $slug, ')
          ..write('baseUrl: $baseUrl, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $CustomProvidersTable extends CustomProviders
    with TableInfo<$CustomProvidersTable, CustomProviderRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $CustomProvidersTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _slugMeta = const VerificationMeta('slug');
  @override
  late final GeneratedColumn<String> slug = GeneratedColumn<String>(
    'slug',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _nameMeta = const VerificationMeta('name');
  @override
  late final GeneratedColumn<String> name = GeneratedColumn<String>(
    'name',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _baseUrlMeta = const VerificationMeta(
    'baseUrl',
  );
  @override
  late final GeneratedColumn<String> baseUrl = GeneratedColumn<String>(
    'base_url',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _apiFormatMeta = const VerificationMeta(
    'apiFormat',
  );
  @override
  late final GeneratedColumn<String> apiFormat = GeneratedColumn<String>(
    'api_format',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _modelIdsMeta = const VerificationMeta(
    'modelIds',
  );
  @override
  late final GeneratedColumn<String> modelIds = GeneratedColumn<String>(
    'model_ids',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _authHeaderMeta = const VerificationMeta(
    'authHeader',
  );
  @override
  late final GeneratedColumn<String> authHeader = GeneratedColumn<String>(
    'auth_header',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _requiresKeyMeta = const VerificationMeta(
    'requiresKey',
  );
  @override
  late final GeneratedColumn<bool> requiresKey = GeneratedColumn<bool>(
    'requires_key',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("requires_key" IN (0, 1))',
    ),
    defaultValue: const Constant(true),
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
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    slug,
    name,
    baseUrl,
    apiFormat,
    modelIds,
    authHeader,
    requiresKey,
    createdAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'custom_providers';
  @override
  VerificationContext validateIntegrity(
    Insertable<CustomProviderRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('slug')) {
      context.handle(
        _slugMeta,
        slug.isAcceptableOrUnknown(data['slug']!, _slugMeta),
      );
    } else if (isInserting) {
      context.missing(_slugMeta);
    }
    if (data.containsKey('name')) {
      context.handle(
        _nameMeta,
        name.isAcceptableOrUnknown(data['name']!, _nameMeta),
      );
    } else if (isInserting) {
      context.missing(_nameMeta);
    }
    if (data.containsKey('base_url')) {
      context.handle(
        _baseUrlMeta,
        baseUrl.isAcceptableOrUnknown(data['base_url']!, _baseUrlMeta),
      );
    } else if (isInserting) {
      context.missing(_baseUrlMeta);
    }
    if (data.containsKey('api_format')) {
      context.handle(
        _apiFormatMeta,
        apiFormat.isAcceptableOrUnknown(data['api_format']!, _apiFormatMeta),
      );
    } else if (isInserting) {
      context.missing(_apiFormatMeta);
    }
    if (data.containsKey('model_ids')) {
      context.handle(
        _modelIdsMeta,
        modelIds.isAcceptableOrUnknown(data['model_ids']!, _modelIdsMeta),
      );
    } else if (isInserting) {
      context.missing(_modelIdsMeta);
    }
    if (data.containsKey('auth_header')) {
      context.handle(
        _authHeaderMeta,
        authHeader.isAcceptableOrUnknown(data['auth_header']!, _authHeaderMeta),
      );
    }
    if (data.containsKey('requires_key')) {
      context.handle(
        _requiresKeyMeta,
        requiresKey.isAcceptableOrUnknown(
          data['requires_key']!,
          _requiresKeyMeta,
        ),
      );
    }
    if (data.containsKey('created_at')) {
      context.handle(
        _createdAtMeta,
        createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta),
      );
    } else if (isInserting) {
      context.missing(_createdAtMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {slug};
  @override
  CustomProviderRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return CustomProviderRow(
      slug: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}slug'],
      )!,
      name: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}name'],
      )!,
      baseUrl: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}base_url'],
      )!,
      apiFormat: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}api_format'],
      )!,
      modelIds: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}model_ids'],
      )!,
      authHeader: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}auth_header'],
      ),
      requiresKey: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}requires_key'],
      )!,
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}created_at'],
      )!,
    );
  }

  @override
  $CustomProvidersTable createAlias(String alias) {
    return $CustomProvidersTable(attachedDatabase, alias);
  }
}

class CustomProviderRow extends DataClass
    implements Insertable<CustomProviderRow> {
  final String slug;
  final String name;
  final String baseUrl;
  final String apiFormat;
  final String modelIds;
  final String? authHeader;
  final bool requiresKey;
  final DateTime createdAt;
  const CustomProviderRow({
    required this.slug,
    required this.name,
    required this.baseUrl,
    required this.apiFormat,
    required this.modelIds,
    this.authHeader,
    required this.requiresKey,
    required this.createdAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['slug'] = Variable<String>(slug);
    map['name'] = Variable<String>(name);
    map['base_url'] = Variable<String>(baseUrl);
    map['api_format'] = Variable<String>(apiFormat);
    map['model_ids'] = Variable<String>(modelIds);
    if (!nullToAbsent || authHeader != null) {
      map['auth_header'] = Variable<String>(authHeader);
    }
    map['requires_key'] = Variable<bool>(requiresKey);
    map['created_at'] = Variable<DateTime>(createdAt);
    return map;
  }

  CustomProvidersCompanion toCompanion(bool nullToAbsent) {
    return CustomProvidersCompanion(
      slug: Value(slug),
      name: Value(name),
      baseUrl: Value(baseUrl),
      apiFormat: Value(apiFormat),
      modelIds: Value(modelIds),
      authHeader: authHeader == null && nullToAbsent
          ? const Value.absent()
          : Value(authHeader),
      requiresKey: Value(requiresKey),
      createdAt: Value(createdAt),
    );
  }

  factory CustomProviderRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return CustomProviderRow(
      slug: serializer.fromJson<String>(json['slug']),
      name: serializer.fromJson<String>(json['name']),
      baseUrl: serializer.fromJson<String>(json['baseUrl']),
      apiFormat: serializer.fromJson<String>(json['apiFormat']),
      modelIds: serializer.fromJson<String>(json['modelIds']),
      authHeader: serializer.fromJson<String?>(json['authHeader']),
      requiresKey: serializer.fromJson<bool>(json['requiresKey']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'slug': serializer.toJson<String>(slug),
      'name': serializer.toJson<String>(name),
      'baseUrl': serializer.toJson<String>(baseUrl),
      'apiFormat': serializer.toJson<String>(apiFormat),
      'modelIds': serializer.toJson<String>(modelIds),
      'authHeader': serializer.toJson<String?>(authHeader),
      'requiresKey': serializer.toJson<bool>(requiresKey),
      'createdAt': serializer.toJson<DateTime>(createdAt),
    };
  }

  CustomProviderRow copyWith({
    String? slug,
    String? name,
    String? baseUrl,
    String? apiFormat,
    String? modelIds,
    Value<String?> authHeader = const Value.absent(),
    bool? requiresKey,
    DateTime? createdAt,
  }) => CustomProviderRow(
    slug: slug ?? this.slug,
    name: name ?? this.name,
    baseUrl: baseUrl ?? this.baseUrl,
    apiFormat: apiFormat ?? this.apiFormat,
    modelIds: modelIds ?? this.modelIds,
    authHeader: authHeader.present ? authHeader.value : this.authHeader,
    requiresKey: requiresKey ?? this.requiresKey,
    createdAt: createdAt ?? this.createdAt,
  );
  CustomProviderRow copyWithCompanion(CustomProvidersCompanion data) {
    return CustomProviderRow(
      slug: data.slug.present ? data.slug.value : this.slug,
      name: data.name.present ? data.name.value : this.name,
      baseUrl: data.baseUrl.present ? data.baseUrl.value : this.baseUrl,
      apiFormat: data.apiFormat.present ? data.apiFormat.value : this.apiFormat,
      modelIds: data.modelIds.present ? data.modelIds.value : this.modelIds,
      authHeader: data.authHeader.present
          ? data.authHeader.value
          : this.authHeader,
      requiresKey: data.requiresKey.present
          ? data.requiresKey.value
          : this.requiresKey,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('CustomProviderRow(')
          ..write('slug: $slug, ')
          ..write('name: $name, ')
          ..write('baseUrl: $baseUrl, ')
          ..write('apiFormat: $apiFormat, ')
          ..write('modelIds: $modelIds, ')
          ..write('authHeader: $authHeader, ')
          ..write('requiresKey: $requiresKey, ')
          ..write('createdAt: $createdAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    slug,
    name,
    baseUrl,
    apiFormat,
    modelIds,
    authHeader,
    requiresKey,
    createdAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is CustomProviderRow &&
          other.slug == this.slug &&
          other.name == this.name &&
          other.baseUrl == this.baseUrl &&
          other.apiFormat == this.apiFormat &&
          other.modelIds == this.modelIds &&
          other.authHeader == this.authHeader &&
          other.requiresKey == this.requiresKey &&
          other.createdAt == this.createdAt);
}

class CustomProvidersCompanion extends UpdateCompanion<CustomProviderRow> {
  final Value<String> slug;
  final Value<String> name;
  final Value<String> baseUrl;
  final Value<String> apiFormat;
  final Value<String> modelIds;
  final Value<String?> authHeader;
  final Value<bool> requiresKey;
  final Value<DateTime> createdAt;
  final Value<int> rowid;
  const CustomProvidersCompanion({
    this.slug = const Value.absent(),
    this.name = const Value.absent(),
    this.baseUrl = const Value.absent(),
    this.apiFormat = const Value.absent(),
    this.modelIds = const Value.absent(),
    this.authHeader = const Value.absent(),
    this.requiresKey = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  CustomProvidersCompanion.insert({
    required String slug,
    required String name,
    required String baseUrl,
    required String apiFormat,
    required String modelIds,
    this.authHeader = const Value.absent(),
    this.requiresKey = const Value.absent(),
    required DateTime createdAt,
    this.rowid = const Value.absent(),
  }) : slug = Value(slug),
       name = Value(name),
       baseUrl = Value(baseUrl),
       apiFormat = Value(apiFormat),
       modelIds = Value(modelIds),
       createdAt = Value(createdAt);
  static Insertable<CustomProviderRow> custom({
    Expression<String>? slug,
    Expression<String>? name,
    Expression<String>? baseUrl,
    Expression<String>? apiFormat,
    Expression<String>? modelIds,
    Expression<String>? authHeader,
    Expression<bool>? requiresKey,
    Expression<DateTime>? createdAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (slug != null) 'slug': slug,
      if (name != null) 'name': name,
      if (baseUrl != null) 'base_url': baseUrl,
      if (apiFormat != null) 'api_format': apiFormat,
      if (modelIds != null) 'model_ids': modelIds,
      if (authHeader != null) 'auth_header': authHeader,
      if (requiresKey != null) 'requires_key': requiresKey,
      if (createdAt != null) 'created_at': createdAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  CustomProvidersCompanion copyWith({
    Value<String>? slug,
    Value<String>? name,
    Value<String>? baseUrl,
    Value<String>? apiFormat,
    Value<String>? modelIds,
    Value<String?>? authHeader,
    Value<bool>? requiresKey,
    Value<DateTime>? createdAt,
    Value<int>? rowid,
  }) {
    return CustomProvidersCompanion(
      slug: slug ?? this.slug,
      name: name ?? this.name,
      baseUrl: baseUrl ?? this.baseUrl,
      apiFormat: apiFormat ?? this.apiFormat,
      modelIds: modelIds ?? this.modelIds,
      authHeader: authHeader ?? this.authHeader,
      requiresKey: requiresKey ?? this.requiresKey,
      createdAt: createdAt ?? this.createdAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (slug.present) {
      map['slug'] = Variable<String>(slug.value);
    }
    if (name.present) {
      map['name'] = Variable<String>(name.value);
    }
    if (baseUrl.present) {
      map['base_url'] = Variable<String>(baseUrl.value);
    }
    if (apiFormat.present) {
      map['api_format'] = Variable<String>(apiFormat.value);
    }
    if (modelIds.present) {
      map['model_ids'] = Variable<String>(modelIds.value);
    }
    if (authHeader.present) {
      map['auth_header'] = Variable<String>(authHeader.value);
    }
    if (requiresKey.present) {
      map['requires_key'] = Variable<bool>(requiresKey.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<DateTime>(createdAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('CustomProvidersCompanion(')
          ..write('slug: $slug, ')
          ..write('name: $name, ')
          ..write('baseUrl: $baseUrl, ')
          ..write('apiFormat: $apiFormat, ')
          ..write('modelIds: $modelIds, ')
          ..write('authHeader: $authHeader, ')
          ..write('requiresKey: $requiresKey, ')
          ..write('createdAt: $createdAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $CapabilityResultsTable extends CapabilityResults
    with TableInfo<$CapabilityResultsTable, CapabilityResultRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $CapabilityResultsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _rowIdMeta = const VerificationMeta('rowId');
  @override
  late final GeneratedColumn<String> rowId = GeneratedColumn<String>(
    'row_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _capabilityMeta = const VerificationMeta(
    'capability',
  );
  @override
  late final GeneratedColumn<String> capability = GeneratedColumn<String>(
    'capability',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _okMeta = const VerificationMeta('ok');
  @override
  late final GeneratedColumn<bool> ok = GeneratedColumn<bool>(
    'ok',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("ok" IN (0, 1))',
    ),
  );
  static const VerificationMeta _probedAtMeta = const VerificationMeta(
    'probedAt',
  );
  @override
  late final GeneratedColumn<DateTime> probedAt = GeneratedColumn<DateTime>(
    'probed_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _detailMeta = const VerificationMeta('detail');
  @override
  late final GeneratedColumn<String> detail = GeneratedColumn<String>(
    'detail',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [
    rowId,
    capability,
    ok,
    probedAt,
    detail,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'capability_results';
  @override
  VerificationContext validateIntegrity(
    Insertable<CapabilityResultRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('row_id')) {
      context.handle(
        _rowIdMeta,
        rowId.isAcceptableOrUnknown(data['row_id']!, _rowIdMeta),
      );
    } else if (isInserting) {
      context.missing(_rowIdMeta);
    }
    if (data.containsKey('capability')) {
      context.handle(
        _capabilityMeta,
        capability.isAcceptableOrUnknown(data['capability']!, _capabilityMeta),
      );
    } else if (isInserting) {
      context.missing(_capabilityMeta);
    }
    if (data.containsKey('ok')) {
      context.handle(_okMeta, ok.isAcceptableOrUnknown(data['ok']!, _okMeta));
    } else if (isInserting) {
      context.missing(_okMeta);
    }
    if (data.containsKey('probed_at')) {
      context.handle(
        _probedAtMeta,
        probedAt.isAcceptableOrUnknown(data['probed_at']!, _probedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_probedAtMeta);
    }
    if (data.containsKey('detail')) {
      context.handle(
        _detailMeta,
        detail.isAcceptableOrUnknown(data['detail']!, _detailMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {rowId, capability};
  @override
  CapabilityResultRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return CapabilityResultRow(
      rowId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}row_id'],
      )!,
      capability: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}capability'],
      )!,
      ok: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}ok'],
      )!,
      probedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}probed_at'],
      )!,
      detail: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}detail'],
      ),
    );
  }

  @override
  $CapabilityResultsTable createAlias(String alias) {
    return $CapabilityResultsTable(attachedDatabase, alias);
  }
}

class CapabilityResultRow extends DataClass
    implements Insertable<CapabilityResultRow> {
  final String rowId;
  final String capability;
  final bool ok;
  final DateTime probedAt;

  /// A short Persian reason, set when the capability is missing.
  final String? detail;
  const CapabilityResultRow({
    required this.rowId,
    required this.capability,
    required this.ok,
    required this.probedAt,
    this.detail,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['row_id'] = Variable<String>(rowId);
    map['capability'] = Variable<String>(capability);
    map['ok'] = Variable<bool>(ok);
    map['probed_at'] = Variable<DateTime>(probedAt);
    if (!nullToAbsent || detail != null) {
      map['detail'] = Variable<String>(detail);
    }
    return map;
  }

  CapabilityResultsCompanion toCompanion(bool nullToAbsent) {
    return CapabilityResultsCompanion(
      rowId: Value(rowId),
      capability: Value(capability),
      ok: Value(ok),
      probedAt: Value(probedAt),
      detail: detail == null && nullToAbsent
          ? const Value.absent()
          : Value(detail),
    );
  }

  factory CapabilityResultRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return CapabilityResultRow(
      rowId: serializer.fromJson<String>(json['rowId']),
      capability: serializer.fromJson<String>(json['capability']),
      ok: serializer.fromJson<bool>(json['ok']),
      probedAt: serializer.fromJson<DateTime>(json['probedAt']),
      detail: serializer.fromJson<String?>(json['detail']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'rowId': serializer.toJson<String>(rowId),
      'capability': serializer.toJson<String>(capability),
      'ok': serializer.toJson<bool>(ok),
      'probedAt': serializer.toJson<DateTime>(probedAt),
      'detail': serializer.toJson<String?>(detail),
    };
  }

  CapabilityResultRow copyWith({
    String? rowId,
    String? capability,
    bool? ok,
    DateTime? probedAt,
    Value<String?> detail = const Value.absent(),
  }) => CapabilityResultRow(
    rowId: rowId ?? this.rowId,
    capability: capability ?? this.capability,
    ok: ok ?? this.ok,
    probedAt: probedAt ?? this.probedAt,
    detail: detail.present ? detail.value : this.detail,
  );
  CapabilityResultRow copyWithCompanion(CapabilityResultsCompanion data) {
    return CapabilityResultRow(
      rowId: data.rowId.present ? data.rowId.value : this.rowId,
      capability: data.capability.present
          ? data.capability.value
          : this.capability,
      ok: data.ok.present ? data.ok.value : this.ok,
      probedAt: data.probedAt.present ? data.probedAt.value : this.probedAt,
      detail: data.detail.present ? data.detail.value : this.detail,
    );
  }

  @override
  String toString() {
    return (StringBuffer('CapabilityResultRow(')
          ..write('rowId: $rowId, ')
          ..write('capability: $capability, ')
          ..write('ok: $ok, ')
          ..write('probedAt: $probedAt, ')
          ..write('detail: $detail')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(rowId, capability, ok, probedAt, detail);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is CapabilityResultRow &&
          other.rowId == this.rowId &&
          other.capability == this.capability &&
          other.ok == this.ok &&
          other.probedAt == this.probedAt &&
          other.detail == this.detail);
}

class CapabilityResultsCompanion extends UpdateCompanion<CapabilityResultRow> {
  final Value<String> rowId;
  final Value<String> capability;
  final Value<bool> ok;
  final Value<DateTime> probedAt;
  final Value<String?> detail;
  final Value<int> rowid;
  const CapabilityResultsCompanion({
    this.rowId = const Value.absent(),
    this.capability = const Value.absent(),
    this.ok = const Value.absent(),
    this.probedAt = const Value.absent(),
    this.detail = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  CapabilityResultsCompanion.insert({
    required String rowId,
    required String capability,
    required bool ok,
    required DateTime probedAt,
    this.detail = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : rowId = Value(rowId),
       capability = Value(capability),
       ok = Value(ok),
       probedAt = Value(probedAt);
  static Insertable<CapabilityResultRow> custom({
    Expression<String>? rowId,
    Expression<String>? capability,
    Expression<bool>? ok,
    Expression<DateTime>? probedAt,
    Expression<String>? detail,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (rowId != null) 'row_id': rowId,
      if (capability != null) 'capability': capability,
      if (ok != null) 'ok': ok,
      if (probedAt != null) 'probed_at': probedAt,
      if (detail != null) 'detail': detail,
      if (rowid != null) 'rowid': rowid,
    });
  }

  CapabilityResultsCompanion copyWith({
    Value<String>? rowId,
    Value<String>? capability,
    Value<bool>? ok,
    Value<DateTime>? probedAt,
    Value<String?>? detail,
    Value<int>? rowid,
  }) {
    return CapabilityResultsCompanion(
      rowId: rowId ?? this.rowId,
      capability: capability ?? this.capability,
      ok: ok ?? this.ok,
      probedAt: probedAt ?? this.probedAt,
      detail: detail ?? this.detail,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (rowId.present) {
      map['row_id'] = Variable<String>(rowId.value);
    }
    if (capability.present) {
      map['capability'] = Variable<String>(capability.value);
    }
    if (ok.present) {
      map['ok'] = Variable<bool>(ok.value);
    }
    if (probedAt.present) {
      map['probed_at'] = Variable<DateTime>(probedAt.value);
    }
    if (detail.present) {
      map['detail'] = Variable<String>(detail.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('CapabilityResultsCompanion(')
          ..write('rowId: $rowId, ')
          ..write('capability: $capability, ')
          ..write('ok: $ok, ')
          ..write('probedAt: $probedAt, ')
          ..write('detail: $detail, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $UsageSamplesTable extends UsageSamples
    with TableInfo<$UsageSamplesTable, UsageSampleRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $UsageSamplesTable(this.attachedDatabase, [this._alias]);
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
  static const VerificationMeta _providerSlugMeta = const VerificationMeta(
    'providerSlug',
  );
  @override
  late final GeneratedColumn<String> providerSlug = GeneratedColumn<String>(
    'provider_slug',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _probedAtMeta = const VerificationMeta(
    'probedAt',
  );
  @override
  late final GeneratedColumn<DateTime> probedAt = GeneratedColumn<DateTime>(
    'probed_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _promptTokensMeta = const VerificationMeta(
    'promptTokens',
  );
  @override
  late final GeneratedColumn<int> promptTokens = GeneratedColumn<int>(
    'prompt_tokens',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _completionTokensMeta = const VerificationMeta(
    'completionTokens',
  );
  @override
  late final GeneratedColumn<int> completionTokens = GeneratedColumn<int>(
    'completion_tokens',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _totalTokensMeta = const VerificationMeta(
    'totalTokens',
  );
  @override
  late final GeneratedColumn<int> totalTokens = GeneratedColumn<int>(
    'total_tokens',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    providerSlug,
    probedAt,
    promptTokens,
    completionTokens,
    totalTokens,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'usage_samples';
  @override
  VerificationContext validateIntegrity(
    Insertable<UsageSampleRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('provider_slug')) {
      context.handle(
        _providerSlugMeta,
        providerSlug.isAcceptableOrUnknown(
          data['provider_slug']!,
          _providerSlugMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_providerSlugMeta);
    }
    if (data.containsKey('probed_at')) {
      context.handle(
        _probedAtMeta,
        probedAt.isAcceptableOrUnknown(data['probed_at']!, _probedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_probedAtMeta);
    }
    if (data.containsKey('prompt_tokens')) {
      context.handle(
        _promptTokensMeta,
        promptTokens.isAcceptableOrUnknown(
          data['prompt_tokens']!,
          _promptTokensMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_promptTokensMeta);
    }
    if (data.containsKey('completion_tokens')) {
      context.handle(
        _completionTokensMeta,
        completionTokens.isAcceptableOrUnknown(
          data['completion_tokens']!,
          _completionTokensMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_completionTokensMeta);
    }
    if (data.containsKey('total_tokens')) {
      context.handle(
        _totalTokensMeta,
        totalTokens.isAcceptableOrUnknown(
          data['total_tokens']!,
          _totalTokensMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_totalTokensMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  UsageSampleRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return UsageSampleRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      providerSlug: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}provider_slug'],
      )!,
      probedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}probed_at'],
      )!,
      promptTokens: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}prompt_tokens'],
      )!,
      completionTokens: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}completion_tokens'],
      )!,
      totalTokens: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}total_tokens'],
      )!,
    );
  }

  @override
  $UsageSamplesTable createAlias(String alias) {
    return $UsageSamplesTable(attachedDatabase, alias);
  }
}

class UsageSampleRow extends DataClass implements Insertable<UsageSampleRow> {
  final int id;

  /// The provider slug that answered the request.
  final String providerSlug;

  /// When the request was made.
  final DateTime probedAt;

  /// Tokens the provider charged for the request.
  final int promptTokens;

  /// Tokens the provider generated for the request.
  final int completionTokens;

  /// The provider-reported total.
  final int totalTokens;
  const UsageSampleRow({
    required this.id,
    required this.providerSlug,
    required this.probedAt,
    required this.promptTokens,
    required this.completionTokens,
    required this.totalTokens,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['provider_slug'] = Variable<String>(providerSlug);
    map['probed_at'] = Variable<DateTime>(probedAt);
    map['prompt_tokens'] = Variable<int>(promptTokens);
    map['completion_tokens'] = Variable<int>(completionTokens);
    map['total_tokens'] = Variable<int>(totalTokens);
    return map;
  }

  UsageSamplesCompanion toCompanion(bool nullToAbsent) {
    return UsageSamplesCompanion(
      id: Value(id),
      providerSlug: Value(providerSlug),
      probedAt: Value(probedAt),
      promptTokens: Value(promptTokens),
      completionTokens: Value(completionTokens),
      totalTokens: Value(totalTokens),
    );
  }

  factory UsageSampleRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return UsageSampleRow(
      id: serializer.fromJson<int>(json['id']),
      providerSlug: serializer.fromJson<String>(json['providerSlug']),
      probedAt: serializer.fromJson<DateTime>(json['probedAt']),
      promptTokens: serializer.fromJson<int>(json['promptTokens']),
      completionTokens: serializer.fromJson<int>(json['completionTokens']),
      totalTokens: serializer.fromJson<int>(json['totalTokens']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'providerSlug': serializer.toJson<String>(providerSlug),
      'probedAt': serializer.toJson<DateTime>(probedAt),
      'promptTokens': serializer.toJson<int>(promptTokens),
      'completionTokens': serializer.toJson<int>(completionTokens),
      'totalTokens': serializer.toJson<int>(totalTokens),
    };
  }

  UsageSampleRow copyWith({
    int? id,
    String? providerSlug,
    DateTime? probedAt,
    int? promptTokens,
    int? completionTokens,
    int? totalTokens,
  }) => UsageSampleRow(
    id: id ?? this.id,
    providerSlug: providerSlug ?? this.providerSlug,
    probedAt: probedAt ?? this.probedAt,
    promptTokens: promptTokens ?? this.promptTokens,
    completionTokens: completionTokens ?? this.completionTokens,
    totalTokens: totalTokens ?? this.totalTokens,
  );
  UsageSampleRow copyWithCompanion(UsageSamplesCompanion data) {
    return UsageSampleRow(
      id: data.id.present ? data.id.value : this.id,
      providerSlug: data.providerSlug.present
          ? data.providerSlug.value
          : this.providerSlug,
      probedAt: data.probedAt.present ? data.probedAt.value : this.probedAt,
      promptTokens: data.promptTokens.present
          ? data.promptTokens.value
          : this.promptTokens,
      completionTokens: data.completionTokens.present
          ? data.completionTokens.value
          : this.completionTokens,
      totalTokens: data.totalTokens.present
          ? data.totalTokens.value
          : this.totalTokens,
    );
  }

  @override
  String toString() {
    return (StringBuffer('UsageSampleRow(')
          ..write('id: $id, ')
          ..write('providerSlug: $providerSlug, ')
          ..write('probedAt: $probedAt, ')
          ..write('promptTokens: $promptTokens, ')
          ..write('completionTokens: $completionTokens, ')
          ..write('totalTokens: $totalTokens')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    providerSlug,
    probedAt,
    promptTokens,
    completionTokens,
    totalTokens,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is UsageSampleRow &&
          other.id == this.id &&
          other.providerSlug == this.providerSlug &&
          other.probedAt == this.probedAt &&
          other.promptTokens == this.promptTokens &&
          other.completionTokens == this.completionTokens &&
          other.totalTokens == this.totalTokens);
}

class UsageSamplesCompanion extends UpdateCompanion<UsageSampleRow> {
  final Value<int> id;
  final Value<String> providerSlug;
  final Value<DateTime> probedAt;
  final Value<int> promptTokens;
  final Value<int> completionTokens;
  final Value<int> totalTokens;
  const UsageSamplesCompanion({
    this.id = const Value.absent(),
    this.providerSlug = const Value.absent(),
    this.probedAt = const Value.absent(),
    this.promptTokens = const Value.absent(),
    this.completionTokens = const Value.absent(),
    this.totalTokens = const Value.absent(),
  });
  UsageSamplesCompanion.insert({
    this.id = const Value.absent(),
    required String providerSlug,
    required DateTime probedAt,
    required int promptTokens,
    required int completionTokens,
    required int totalTokens,
  }) : providerSlug = Value(providerSlug),
       probedAt = Value(probedAt),
       promptTokens = Value(promptTokens),
       completionTokens = Value(completionTokens),
       totalTokens = Value(totalTokens);
  static Insertable<UsageSampleRow> custom({
    Expression<int>? id,
    Expression<String>? providerSlug,
    Expression<DateTime>? probedAt,
    Expression<int>? promptTokens,
    Expression<int>? completionTokens,
    Expression<int>? totalTokens,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (providerSlug != null) 'provider_slug': providerSlug,
      if (probedAt != null) 'probed_at': probedAt,
      if (promptTokens != null) 'prompt_tokens': promptTokens,
      if (completionTokens != null) 'completion_tokens': completionTokens,
      if (totalTokens != null) 'total_tokens': totalTokens,
    });
  }

  UsageSamplesCompanion copyWith({
    Value<int>? id,
    Value<String>? providerSlug,
    Value<DateTime>? probedAt,
    Value<int>? promptTokens,
    Value<int>? completionTokens,
    Value<int>? totalTokens,
  }) {
    return UsageSamplesCompanion(
      id: id ?? this.id,
      providerSlug: providerSlug ?? this.providerSlug,
      probedAt: probedAt ?? this.probedAt,
      promptTokens: promptTokens ?? this.promptTokens,
      completionTokens: completionTokens ?? this.completionTokens,
      totalTokens: totalTokens ?? this.totalTokens,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (providerSlug.present) {
      map['provider_slug'] = Variable<String>(providerSlug.value);
    }
    if (probedAt.present) {
      map['probed_at'] = Variable<DateTime>(probedAt.value);
    }
    if (promptTokens.present) {
      map['prompt_tokens'] = Variable<int>(promptTokens.value);
    }
    if (completionTokens.present) {
      map['completion_tokens'] = Variable<int>(completionTokens.value);
    }
    if (totalTokens.present) {
      map['total_tokens'] = Variable<int>(totalTokens.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('UsageSamplesCompanion(')
          ..write('id: $id, ')
          ..write('providerSlug: $providerSlug, ')
          ..write('probedAt: $probedAt, ')
          ..write('promptTokens: $promptTokens, ')
          ..write('completionTokens: $completionTokens, ')
          ..write('totalTokens: $totalTokens')
          ..write(')'))
        .toString();
  }
}

class $LiveProbeHistoryTable extends LiveProbeHistory
    with TableInfo<$LiveProbeHistoryTable, LiveProbeHistoryRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $LiveProbeHistoryTable(this.attachedDatabase, [this._alias]);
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
  static const VerificationMeta _providerSlugMeta = const VerificationMeta(
    'providerSlug',
  );
  @override
  late final GeneratedColumn<String> providerSlug = GeneratedColumn<String>(
    'provider_slug',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _modelIdMeta = const VerificationMeta(
    'modelId',
  );
  @override
  late final GeneratedColumn<String> modelId = GeneratedColumn<String>(
    'model_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _okMeta = const VerificationMeta('ok');
  @override
  late final GeneratedColumn<bool> ok = GeneratedColumn<bool>(
    'ok',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("ok" IN (0, 1))',
    ),
  );
  static const VerificationMeta _latencyMsMeta = const VerificationMeta(
    'latencyMs',
  );
  @override
  late final GeneratedColumn<int> latencyMs = GeneratedColumn<int>(
    'latency_ms',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _errorKindMeta = const VerificationMeta(
    'errorKind',
  );
  @override
  late final GeneratedColumn<String> errorKind = GeneratedColumn<String>(
    'error_kind',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _probedAtMeta = const VerificationMeta(
    'probedAt',
  );
  @override
  late final GeneratedColumn<DateTime> probedAt = GeneratedColumn<DateTime>(
    'probed_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    providerSlug,
    modelId,
    ok,
    latencyMs,
    errorKind,
    probedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'live_probe_history';
  @override
  VerificationContext validateIntegrity(
    Insertable<LiveProbeHistoryRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('provider_slug')) {
      context.handle(
        _providerSlugMeta,
        providerSlug.isAcceptableOrUnknown(
          data['provider_slug']!,
          _providerSlugMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_providerSlugMeta);
    }
    if (data.containsKey('model_id')) {
      context.handle(
        _modelIdMeta,
        modelId.isAcceptableOrUnknown(data['model_id']!, _modelIdMeta),
      );
    } else if (isInserting) {
      context.missing(_modelIdMeta);
    }
    if (data.containsKey('ok')) {
      context.handle(_okMeta, ok.isAcceptableOrUnknown(data['ok']!, _okMeta));
    } else if (isInserting) {
      context.missing(_okMeta);
    }
    if (data.containsKey('latency_ms')) {
      context.handle(
        _latencyMsMeta,
        latencyMs.isAcceptableOrUnknown(data['latency_ms']!, _latencyMsMeta),
      );
    } else if (isInserting) {
      context.missing(_latencyMsMeta);
    }
    if (data.containsKey('error_kind')) {
      context.handle(
        _errorKindMeta,
        errorKind.isAcceptableOrUnknown(data['error_kind']!, _errorKindMeta),
      );
    }
    if (data.containsKey('probed_at')) {
      context.handle(
        _probedAtMeta,
        probedAt.isAcceptableOrUnknown(data['probed_at']!, _probedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_probedAtMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  LiveProbeHistoryRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return LiveProbeHistoryRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      providerSlug: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}provider_slug'],
      )!,
      modelId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}model_id'],
      )!,
      ok: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}ok'],
      )!,
      latencyMs: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}latency_ms'],
      )!,
      errorKind: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}error_kind'],
      ),
      probedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}probed_at'],
      )!,
    );
  }

  @override
  $LiveProbeHistoryTable createAlias(String alias) {
    return $LiveProbeHistoryTable(attachedDatabase, alias);
  }
}

class LiveProbeHistoryRow extends DataClass
    implements Insertable<LiveProbeHistoryRow> {
  final int id;
  final String providerSlug;
  final String modelId;
  final bool ok;
  final int latencyMs;

  /// Error class of a failed probe: an HTTP status (`http-429`) or a typed
  /// transport kind (`timeout`, `network`). Null when the model answered.
  final String? errorKind;
  final DateTime probedAt;
  const LiveProbeHistoryRow({
    required this.id,
    required this.providerSlug,
    required this.modelId,
    required this.ok,
    required this.latencyMs,
    this.errorKind,
    required this.probedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['provider_slug'] = Variable<String>(providerSlug);
    map['model_id'] = Variable<String>(modelId);
    map['ok'] = Variable<bool>(ok);
    map['latency_ms'] = Variable<int>(latencyMs);
    if (!nullToAbsent || errorKind != null) {
      map['error_kind'] = Variable<String>(errorKind);
    }
    map['probed_at'] = Variable<DateTime>(probedAt);
    return map;
  }

  LiveProbeHistoryCompanion toCompanion(bool nullToAbsent) {
    return LiveProbeHistoryCompanion(
      id: Value(id),
      providerSlug: Value(providerSlug),
      modelId: Value(modelId),
      ok: Value(ok),
      latencyMs: Value(latencyMs),
      errorKind: errorKind == null && nullToAbsent
          ? const Value.absent()
          : Value(errorKind),
      probedAt: Value(probedAt),
    );
  }

  factory LiveProbeHistoryRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return LiveProbeHistoryRow(
      id: serializer.fromJson<int>(json['id']),
      providerSlug: serializer.fromJson<String>(json['providerSlug']),
      modelId: serializer.fromJson<String>(json['modelId']),
      ok: serializer.fromJson<bool>(json['ok']),
      latencyMs: serializer.fromJson<int>(json['latencyMs']),
      errorKind: serializer.fromJson<String?>(json['errorKind']),
      probedAt: serializer.fromJson<DateTime>(json['probedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'providerSlug': serializer.toJson<String>(providerSlug),
      'modelId': serializer.toJson<String>(modelId),
      'ok': serializer.toJson<bool>(ok),
      'latencyMs': serializer.toJson<int>(latencyMs),
      'errorKind': serializer.toJson<String?>(errorKind),
      'probedAt': serializer.toJson<DateTime>(probedAt),
    };
  }

  LiveProbeHistoryRow copyWith({
    int? id,
    String? providerSlug,
    String? modelId,
    bool? ok,
    int? latencyMs,
    Value<String?> errorKind = const Value.absent(),
    DateTime? probedAt,
  }) => LiveProbeHistoryRow(
    id: id ?? this.id,
    providerSlug: providerSlug ?? this.providerSlug,
    modelId: modelId ?? this.modelId,
    ok: ok ?? this.ok,
    latencyMs: latencyMs ?? this.latencyMs,
    errorKind: errorKind.present ? errorKind.value : this.errorKind,
    probedAt: probedAt ?? this.probedAt,
  );
  LiveProbeHistoryRow copyWithCompanion(LiveProbeHistoryCompanion data) {
    return LiveProbeHistoryRow(
      id: data.id.present ? data.id.value : this.id,
      providerSlug: data.providerSlug.present
          ? data.providerSlug.value
          : this.providerSlug,
      modelId: data.modelId.present ? data.modelId.value : this.modelId,
      ok: data.ok.present ? data.ok.value : this.ok,
      latencyMs: data.latencyMs.present ? data.latencyMs.value : this.latencyMs,
      errorKind: data.errorKind.present ? data.errorKind.value : this.errorKind,
      probedAt: data.probedAt.present ? data.probedAt.value : this.probedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('LiveProbeHistoryRow(')
          ..write('id: $id, ')
          ..write('providerSlug: $providerSlug, ')
          ..write('modelId: $modelId, ')
          ..write('ok: $ok, ')
          ..write('latencyMs: $latencyMs, ')
          ..write('errorKind: $errorKind, ')
          ..write('probedAt: $probedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    providerSlug,
    modelId,
    ok,
    latencyMs,
    errorKind,
    probedAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is LiveProbeHistoryRow &&
          other.id == this.id &&
          other.providerSlug == this.providerSlug &&
          other.modelId == this.modelId &&
          other.ok == this.ok &&
          other.latencyMs == this.latencyMs &&
          other.errorKind == this.errorKind &&
          other.probedAt == this.probedAt);
}

class LiveProbeHistoryCompanion extends UpdateCompanion<LiveProbeHistoryRow> {
  final Value<int> id;
  final Value<String> providerSlug;
  final Value<String> modelId;
  final Value<bool> ok;
  final Value<int> latencyMs;
  final Value<String?> errorKind;
  final Value<DateTime> probedAt;
  const LiveProbeHistoryCompanion({
    this.id = const Value.absent(),
    this.providerSlug = const Value.absent(),
    this.modelId = const Value.absent(),
    this.ok = const Value.absent(),
    this.latencyMs = const Value.absent(),
    this.errorKind = const Value.absent(),
    this.probedAt = const Value.absent(),
  });
  LiveProbeHistoryCompanion.insert({
    this.id = const Value.absent(),
    required String providerSlug,
    required String modelId,
    required bool ok,
    required int latencyMs,
    this.errorKind = const Value.absent(),
    required DateTime probedAt,
  }) : providerSlug = Value(providerSlug),
       modelId = Value(modelId),
       ok = Value(ok),
       latencyMs = Value(latencyMs),
       probedAt = Value(probedAt);
  static Insertable<LiveProbeHistoryRow> custom({
    Expression<int>? id,
    Expression<String>? providerSlug,
    Expression<String>? modelId,
    Expression<bool>? ok,
    Expression<int>? latencyMs,
    Expression<String>? errorKind,
    Expression<DateTime>? probedAt,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (providerSlug != null) 'provider_slug': providerSlug,
      if (modelId != null) 'model_id': modelId,
      if (ok != null) 'ok': ok,
      if (latencyMs != null) 'latency_ms': latencyMs,
      if (errorKind != null) 'error_kind': errorKind,
      if (probedAt != null) 'probed_at': probedAt,
    });
  }

  LiveProbeHistoryCompanion copyWith({
    Value<int>? id,
    Value<String>? providerSlug,
    Value<String>? modelId,
    Value<bool>? ok,
    Value<int>? latencyMs,
    Value<String?>? errorKind,
    Value<DateTime>? probedAt,
  }) {
    return LiveProbeHistoryCompanion(
      id: id ?? this.id,
      providerSlug: providerSlug ?? this.providerSlug,
      modelId: modelId ?? this.modelId,
      ok: ok ?? this.ok,
      latencyMs: latencyMs ?? this.latencyMs,
      errorKind: errorKind ?? this.errorKind,
      probedAt: probedAt ?? this.probedAt,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (providerSlug.present) {
      map['provider_slug'] = Variable<String>(providerSlug.value);
    }
    if (modelId.present) {
      map['model_id'] = Variable<String>(modelId.value);
    }
    if (ok.present) {
      map['ok'] = Variable<bool>(ok.value);
    }
    if (latencyMs.present) {
      map['latency_ms'] = Variable<int>(latencyMs.value);
    }
    if (errorKind.present) {
      map['error_kind'] = Variable<String>(errorKind.value);
    }
    if (probedAt.present) {
      map['probed_at'] = Variable<DateTime>(probedAt.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('LiveProbeHistoryCompanion(')
          ..write('id: $id, ')
          ..write('providerSlug: $providerSlug, ')
          ..write('modelId: $modelId, ')
          ..write('ok: $ok, ')
          ..write('latencyMs: $latencyMs, ')
          ..write('errorKind: $errorKind, ')
          ..write('probedAt: $probedAt')
          ..write(')'))
        .toString();
  }
}

class $QualityScoresTable extends QualityScores
    with TableInfo<$QualityScoresTable, QualityScoreRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $QualityScoresTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _providerSlugMeta = const VerificationMeta(
    'providerSlug',
  );
  @override
  late final GeneratedColumn<String> providerSlug = GeneratedColumn<String>(
    'provider_slug',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _modelIdMeta = const VerificationMeta(
    'modelId',
  );
  @override
  late final GeneratedColumn<String> modelId = GeneratedColumn<String>(
    'model_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _scoreMeta = const VerificationMeta('score');
  @override
  late final GeneratedColumn<double> score = GeneratedColumn<double>(
    'score',
    aliasedName,
    false,
    type: DriftSqlType.double,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _testsPassedMeta = const VerificationMeta(
    'testsPassed',
  );
  @override
  late final GeneratedColumn<int> testsPassed = GeneratedColumn<int>(
    'tests_passed',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _testsTotalMeta = const VerificationMeta(
    'testsTotal',
  );
  @override
  late final GeneratedColumn<int> testsTotal = GeneratedColumn<int>(
    'tests_total',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _judgeProviderSlugMeta = const VerificationMeta(
    'judgeProviderSlug',
  );
  @override
  late final GeneratedColumn<String> judgeProviderSlug =
      GeneratedColumn<String>(
        'judge_provider_slug',
        aliasedName,
        true,
        type: DriftSqlType.string,
        requiredDuringInsert: false,
      );
  static const VerificationMeta _evaluatedAtMeta = const VerificationMeta(
    'evaluatedAt',
  );
  @override
  late final GeneratedColumn<DateTime> evaluatedAt = GeneratedColumn<DateTime>(
    'evaluated_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    providerSlug,
    modelId,
    score,
    testsPassed,
    testsTotal,
    judgeProviderSlug,
    evaluatedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'quality_scores';
  @override
  VerificationContext validateIntegrity(
    Insertable<QualityScoreRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('provider_slug')) {
      context.handle(
        _providerSlugMeta,
        providerSlug.isAcceptableOrUnknown(
          data['provider_slug']!,
          _providerSlugMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_providerSlugMeta);
    }
    if (data.containsKey('model_id')) {
      context.handle(
        _modelIdMeta,
        modelId.isAcceptableOrUnknown(data['model_id']!, _modelIdMeta),
      );
    } else if (isInserting) {
      context.missing(_modelIdMeta);
    }
    if (data.containsKey('score')) {
      context.handle(
        _scoreMeta,
        score.isAcceptableOrUnknown(data['score']!, _scoreMeta),
      );
    } else if (isInserting) {
      context.missing(_scoreMeta);
    }
    if (data.containsKey('tests_passed')) {
      context.handle(
        _testsPassedMeta,
        testsPassed.isAcceptableOrUnknown(
          data['tests_passed']!,
          _testsPassedMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_testsPassedMeta);
    }
    if (data.containsKey('tests_total')) {
      context.handle(
        _testsTotalMeta,
        testsTotal.isAcceptableOrUnknown(data['tests_total']!, _testsTotalMeta),
      );
    } else if (isInserting) {
      context.missing(_testsTotalMeta);
    }
    if (data.containsKey('judge_provider_slug')) {
      context.handle(
        _judgeProviderSlugMeta,
        judgeProviderSlug.isAcceptableOrUnknown(
          data['judge_provider_slug']!,
          _judgeProviderSlugMeta,
        ),
      );
    }
    if (data.containsKey('evaluated_at')) {
      context.handle(
        _evaluatedAtMeta,
        evaluatedAt.isAcceptableOrUnknown(
          data['evaluated_at']!,
          _evaluatedAtMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_evaluatedAtMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {providerSlug, modelId};
  @override
  QualityScoreRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return QualityScoreRow(
      providerSlug: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}provider_slug'],
      )!,
      modelId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}model_id'],
      )!,
      score: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}score'],
      )!,
      testsPassed: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}tests_passed'],
      )!,
      testsTotal: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}tests_total'],
      )!,
      judgeProviderSlug: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}judge_provider_slug'],
      ),
      evaluatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}evaluated_at'],
      )!,
    );
  }

  @override
  $QualityScoresTable createAlias(String alias) {
    return $QualityScoresTable(attachedDatabase, alias);
  }
}

class QualityScoreRow extends DataClass implements Insertable<QualityScoreRow> {
  final String providerSlug;
  final String modelId;

  /// Mean score over the eval tests, 0..1.
  final double score;
  final int testsPassed;
  final int testsTotal;

  /// Provider of the judge model, always different from [providerSlug]
  /// when a judge was available; null for local-checks-only scoring.
  final String? judgeProviderSlug;
  final DateTime evaluatedAt;
  const QualityScoreRow({
    required this.providerSlug,
    required this.modelId,
    required this.score,
    required this.testsPassed,
    required this.testsTotal,
    this.judgeProviderSlug,
    required this.evaluatedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['provider_slug'] = Variable<String>(providerSlug);
    map['model_id'] = Variable<String>(modelId);
    map['score'] = Variable<double>(score);
    map['tests_passed'] = Variable<int>(testsPassed);
    map['tests_total'] = Variable<int>(testsTotal);
    if (!nullToAbsent || judgeProviderSlug != null) {
      map['judge_provider_slug'] = Variable<String>(judgeProviderSlug);
    }
    map['evaluated_at'] = Variable<DateTime>(evaluatedAt);
    return map;
  }

  QualityScoresCompanion toCompanion(bool nullToAbsent) {
    return QualityScoresCompanion(
      providerSlug: Value(providerSlug),
      modelId: Value(modelId),
      score: Value(score),
      testsPassed: Value(testsPassed),
      testsTotal: Value(testsTotal),
      judgeProviderSlug: judgeProviderSlug == null && nullToAbsent
          ? const Value.absent()
          : Value(judgeProviderSlug),
      evaluatedAt: Value(evaluatedAt),
    );
  }

  factory QualityScoreRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return QualityScoreRow(
      providerSlug: serializer.fromJson<String>(json['providerSlug']),
      modelId: serializer.fromJson<String>(json['modelId']),
      score: serializer.fromJson<double>(json['score']),
      testsPassed: serializer.fromJson<int>(json['testsPassed']),
      testsTotal: serializer.fromJson<int>(json['testsTotal']),
      judgeProviderSlug: serializer.fromJson<String?>(
        json['judgeProviderSlug'],
      ),
      evaluatedAt: serializer.fromJson<DateTime>(json['evaluatedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'providerSlug': serializer.toJson<String>(providerSlug),
      'modelId': serializer.toJson<String>(modelId),
      'score': serializer.toJson<double>(score),
      'testsPassed': serializer.toJson<int>(testsPassed),
      'testsTotal': serializer.toJson<int>(testsTotal),
      'judgeProviderSlug': serializer.toJson<String?>(judgeProviderSlug),
      'evaluatedAt': serializer.toJson<DateTime>(evaluatedAt),
    };
  }

  QualityScoreRow copyWith({
    String? providerSlug,
    String? modelId,
    double? score,
    int? testsPassed,
    int? testsTotal,
    Value<String?> judgeProviderSlug = const Value.absent(),
    DateTime? evaluatedAt,
  }) => QualityScoreRow(
    providerSlug: providerSlug ?? this.providerSlug,
    modelId: modelId ?? this.modelId,
    score: score ?? this.score,
    testsPassed: testsPassed ?? this.testsPassed,
    testsTotal: testsTotal ?? this.testsTotal,
    judgeProviderSlug: judgeProviderSlug.present
        ? judgeProviderSlug.value
        : this.judgeProviderSlug,
    evaluatedAt: evaluatedAt ?? this.evaluatedAt,
  );
  QualityScoreRow copyWithCompanion(QualityScoresCompanion data) {
    return QualityScoreRow(
      providerSlug: data.providerSlug.present
          ? data.providerSlug.value
          : this.providerSlug,
      modelId: data.modelId.present ? data.modelId.value : this.modelId,
      score: data.score.present ? data.score.value : this.score,
      testsPassed: data.testsPassed.present
          ? data.testsPassed.value
          : this.testsPassed,
      testsTotal: data.testsTotal.present
          ? data.testsTotal.value
          : this.testsTotal,
      judgeProviderSlug: data.judgeProviderSlug.present
          ? data.judgeProviderSlug.value
          : this.judgeProviderSlug,
      evaluatedAt: data.evaluatedAt.present
          ? data.evaluatedAt.value
          : this.evaluatedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('QualityScoreRow(')
          ..write('providerSlug: $providerSlug, ')
          ..write('modelId: $modelId, ')
          ..write('score: $score, ')
          ..write('testsPassed: $testsPassed, ')
          ..write('testsTotal: $testsTotal, ')
          ..write('judgeProviderSlug: $judgeProviderSlug, ')
          ..write('evaluatedAt: $evaluatedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    providerSlug,
    modelId,
    score,
    testsPassed,
    testsTotal,
    judgeProviderSlug,
    evaluatedAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is QualityScoreRow &&
          other.providerSlug == this.providerSlug &&
          other.modelId == this.modelId &&
          other.score == this.score &&
          other.testsPassed == this.testsPassed &&
          other.testsTotal == this.testsTotal &&
          other.judgeProviderSlug == this.judgeProviderSlug &&
          other.evaluatedAt == this.evaluatedAt);
}

class QualityScoresCompanion extends UpdateCompanion<QualityScoreRow> {
  final Value<String> providerSlug;
  final Value<String> modelId;
  final Value<double> score;
  final Value<int> testsPassed;
  final Value<int> testsTotal;
  final Value<String?> judgeProviderSlug;
  final Value<DateTime> evaluatedAt;
  final Value<int> rowid;
  const QualityScoresCompanion({
    this.providerSlug = const Value.absent(),
    this.modelId = const Value.absent(),
    this.score = const Value.absent(),
    this.testsPassed = const Value.absent(),
    this.testsTotal = const Value.absent(),
    this.judgeProviderSlug = const Value.absent(),
    this.evaluatedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  QualityScoresCompanion.insert({
    required String providerSlug,
    required String modelId,
    required double score,
    required int testsPassed,
    required int testsTotal,
    this.judgeProviderSlug = const Value.absent(),
    required DateTime evaluatedAt,
    this.rowid = const Value.absent(),
  }) : providerSlug = Value(providerSlug),
       modelId = Value(modelId),
       score = Value(score),
       testsPassed = Value(testsPassed),
       testsTotal = Value(testsTotal),
       evaluatedAt = Value(evaluatedAt);
  static Insertable<QualityScoreRow> custom({
    Expression<String>? providerSlug,
    Expression<String>? modelId,
    Expression<double>? score,
    Expression<int>? testsPassed,
    Expression<int>? testsTotal,
    Expression<String>? judgeProviderSlug,
    Expression<DateTime>? evaluatedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (providerSlug != null) 'provider_slug': providerSlug,
      if (modelId != null) 'model_id': modelId,
      if (score != null) 'score': score,
      if (testsPassed != null) 'tests_passed': testsPassed,
      if (testsTotal != null) 'tests_total': testsTotal,
      if (judgeProviderSlug != null) 'judge_provider_slug': judgeProviderSlug,
      if (evaluatedAt != null) 'evaluated_at': evaluatedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  QualityScoresCompanion copyWith({
    Value<String>? providerSlug,
    Value<String>? modelId,
    Value<double>? score,
    Value<int>? testsPassed,
    Value<int>? testsTotal,
    Value<String?>? judgeProviderSlug,
    Value<DateTime>? evaluatedAt,
    Value<int>? rowid,
  }) {
    return QualityScoresCompanion(
      providerSlug: providerSlug ?? this.providerSlug,
      modelId: modelId ?? this.modelId,
      score: score ?? this.score,
      testsPassed: testsPassed ?? this.testsPassed,
      testsTotal: testsTotal ?? this.testsTotal,
      judgeProviderSlug: judgeProviderSlug ?? this.judgeProviderSlug,
      evaluatedAt: evaluatedAt ?? this.evaluatedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (providerSlug.present) {
      map['provider_slug'] = Variable<String>(providerSlug.value);
    }
    if (modelId.present) {
      map['model_id'] = Variable<String>(modelId.value);
    }
    if (score.present) {
      map['score'] = Variable<double>(score.value);
    }
    if (testsPassed.present) {
      map['tests_passed'] = Variable<int>(testsPassed.value);
    }
    if (testsTotal.present) {
      map['tests_total'] = Variable<int>(testsTotal.value);
    }
    if (judgeProviderSlug.present) {
      map['judge_provider_slug'] = Variable<String>(judgeProviderSlug.value);
    }
    if (evaluatedAt.present) {
      map['evaluated_at'] = Variable<DateTime>(evaluatedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('QualityScoresCompanion(')
          ..write('providerSlug: $providerSlug, ')
          ..write('modelId: $modelId, ')
          ..write('score: $score, ')
          ..write('testsPassed: $testsPassed, ')
          ..write('testsTotal: $testsTotal, ')
          ..write('judgeProviderSlug: $judgeProviderSlug, ')
          ..write('evaluatedAt: $evaluatedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

abstract class _$AppDatabase extends GeneratedDatabase {
  _$AppDatabase(QueryExecutor e) : super(e);
  $AppDatabaseManager get managers => $AppDatabaseManager(this);
  late final $ProvidersTable providers = $ProvidersTable(this);
  late final $ModelsTable models = $ModelsTable(this);
  late final $ProbesTable probes = $ProbesTable(this);
  late final $MetaTable meta = $MetaTable(this);
  late final $ModelDetailsTable modelDetails = $ModelDetailsTable(this);
  late final $FavoritesTable favorites = $FavoritesTable(this);
  late final $LiveModelsTable liveModels = $LiveModelsTable(this);
  late final $ProviderOverridesTable providerOverrides =
      $ProviderOverridesTable(this);
  late final $CustomProvidersTable customProviders = $CustomProvidersTable(
    this,
  );
  late final $CapabilityResultsTable capabilityResults =
      $CapabilityResultsTable(this);
  late final $UsageSamplesTable usageSamples = $UsageSamplesTable(this);
  late final $LiveProbeHistoryTable liveProbeHistory = $LiveProbeHistoryTable(
    this,
  );
  late final $QualityScoresTable qualityScores = $QualityScoresTable(this);
  @override
  Iterable<TableInfo<Table, Object?>> get allTables =>
      allSchemaEntities.whereType<TableInfo<Table, Object?>>();
  @override
  List<DatabaseSchemaEntity> get allSchemaEntities => [
    providers,
    models,
    probes,
    meta,
    modelDetails,
    favorites,
    liveModels,
    providerOverrides,
    customProviders,
    capabilityResults,
    usageSamples,
    liveProbeHistory,
    qualityScores,
  ];
}

typedef $$ProvidersTableCreateCompanionBuilder =
    ProvidersCompanion Function({
      required String slug,
      required String name,
      Value<String?> baseUrl,
      Value<String?> apiKeyUrl,
      required String status,
      required int freeModelsCount,
      required String verifiedProtocols,
      Value<int> rowid,
    });
typedef $$ProvidersTableUpdateCompanionBuilder =
    ProvidersCompanion Function({
      Value<String> slug,
      Value<String> name,
      Value<String?> baseUrl,
      Value<String?> apiKeyUrl,
      Value<String> status,
      Value<int> freeModelsCount,
      Value<String> verifiedProtocols,
      Value<int> rowid,
    });

class $$ProvidersTableFilterComposer
    extends Composer<_$AppDatabase, $ProvidersTable> {
  $$ProvidersTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get slug => $composableBuilder(
    column: $table.slug,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get baseUrl => $composableBuilder(
    column: $table.baseUrl,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get apiKeyUrl => $composableBuilder(
    column: $table.apiKeyUrl,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get status => $composableBuilder(
    column: $table.status,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get freeModelsCount => $composableBuilder(
    column: $table.freeModelsCount,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get verifiedProtocols => $composableBuilder(
    column: $table.verifiedProtocols,
    builder: (column) => ColumnFilters(column),
  );
}

class $$ProvidersTableOrderingComposer
    extends Composer<_$AppDatabase, $ProvidersTable> {
  $$ProvidersTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get slug => $composableBuilder(
    column: $table.slug,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get baseUrl => $composableBuilder(
    column: $table.baseUrl,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get apiKeyUrl => $composableBuilder(
    column: $table.apiKeyUrl,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get status => $composableBuilder(
    column: $table.status,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get freeModelsCount => $composableBuilder(
    column: $table.freeModelsCount,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get verifiedProtocols => $composableBuilder(
    column: $table.verifiedProtocols,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$ProvidersTableAnnotationComposer
    extends Composer<_$AppDatabase, $ProvidersTable> {
  $$ProvidersTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get slug =>
      $composableBuilder(column: $table.slug, builder: (column) => column);

  GeneratedColumn<String> get name =>
      $composableBuilder(column: $table.name, builder: (column) => column);

  GeneratedColumn<String> get baseUrl =>
      $composableBuilder(column: $table.baseUrl, builder: (column) => column);

  GeneratedColumn<String> get apiKeyUrl =>
      $composableBuilder(column: $table.apiKeyUrl, builder: (column) => column);

  GeneratedColumn<String> get status =>
      $composableBuilder(column: $table.status, builder: (column) => column);

  GeneratedColumn<int> get freeModelsCount => $composableBuilder(
    column: $table.freeModelsCount,
    builder: (column) => column,
  );

  GeneratedColumn<String> get verifiedProtocols => $composableBuilder(
    column: $table.verifiedProtocols,
    builder: (column) => column,
  );
}

class $$ProvidersTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $ProvidersTable,
          Provider,
          $$ProvidersTableFilterComposer,
          $$ProvidersTableOrderingComposer,
          $$ProvidersTableAnnotationComposer,
          $$ProvidersTableCreateCompanionBuilder,
          $$ProvidersTableUpdateCompanionBuilder,
          (Provider, BaseReferences<_$AppDatabase, $ProvidersTable, Provider>),
          Provider,
          PrefetchHooks Function()
        > {
  $$ProvidersTableTableManager(_$AppDatabase db, $ProvidersTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$ProvidersTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$ProvidersTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$ProvidersTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> slug = const Value.absent(),
                Value<String> name = const Value.absent(),
                Value<String?> baseUrl = const Value.absent(),
                Value<String?> apiKeyUrl = const Value.absent(),
                Value<String> status = const Value.absent(),
                Value<int> freeModelsCount = const Value.absent(),
                Value<String> verifiedProtocols = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => ProvidersCompanion(
                slug: slug,
                name: name,
                baseUrl: baseUrl,
                apiKeyUrl: apiKeyUrl,
                status: status,
                freeModelsCount: freeModelsCount,
                verifiedProtocols: verifiedProtocols,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String slug,
                required String name,
                Value<String?> baseUrl = const Value.absent(),
                Value<String?> apiKeyUrl = const Value.absent(),
                required String status,
                required int freeModelsCount,
                required String verifiedProtocols,
                Value<int> rowid = const Value.absent(),
              }) => ProvidersCompanion.insert(
                slug: slug,
                name: name,
                baseUrl: baseUrl,
                apiKeyUrl: apiKeyUrl,
                status: status,
                freeModelsCount: freeModelsCount,
                verifiedProtocols: verifiedProtocols,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$ProvidersTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $ProvidersTable,
      Provider,
      $$ProvidersTableFilterComposer,
      $$ProvidersTableOrderingComposer,
      $$ProvidersTableAnnotationComposer,
      $$ProvidersTableCreateCompanionBuilder,
      $$ProvidersTableUpdateCompanionBuilder,
      (Provider, BaseReferences<_$AppDatabase, $ProvidersTable, Provider>),
      Provider,
      PrefetchHooks Function()
    >;
typedef $$ModelsTableCreateCompanionBuilder =
    ModelsCompanion Function({
      required String rowId,
      required String providerSlug,
      required String providerName,
      required String displayName,
      required String detailPath,
      Value<int?> score,
      Value<int?> contextTokens,
      required String modalities,
      Value<String?> rateLimitText,
      required bool noCreditCard,
      required bool verified,
      required bool free,
      Value<DateTime?> releasedAt,
      required String statusText,
      Value<int> rowid,
    });
typedef $$ModelsTableUpdateCompanionBuilder =
    ModelsCompanion Function({
      Value<String> rowId,
      Value<String> providerSlug,
      Value<String> providerName,
      Value<String> displayName,
      Value<String> detailPath,
      Value<int?> score,
      Value<int?> contextTokens,
      Value<String> modalities,
      Value<String?> rateLimitText,
      Value<bool> noCreditCard,
      Value<bool> verified,
      Value<bool> free,
      Value<DateTime?> releasedAt,
      Value<String> statusText,
      Value<int> rowid,
    });

class $$ModelsTableFilterComposer
    extends Composer<_$AppDatabase, $ModelsTable> {
  $$ModelsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get rowId => $composableBuilder(
    column: $table.rowId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get providerSlug => $composableBuilder(
    column: $table.providerSlug,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get providerName => $composableBuilder(
    column: $table.providerName,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get displayName => $composableBuilder(
    column: $table.displayName,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get detailPath => $composableBuilder(
    column: $table.detailPath,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get score => $composableBuilder(
    column: $table.score,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get contextTokens => $composableBuilder(
    column: $table.contextTokens,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get modalities => $composableBuilder(
    column: $table.modalities,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get rateLimitText => $composableBuilder(
    column: $table.rateLimitText,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get noCreditCard => $composableBuilder(
    column: $table.noCreditCard,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get verified => $composableBuilder(
    column: $table.verified,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get free => $composableBuilder(
    column: $table.free,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get releasedAt => $composableBuilder(
    column: $table.releasedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get statusText => $composableBuilder(
    column: $table.statusText,
    builder: (column) => ColumnFilters(column),
  );
}

class $$ModelsTableOrderingComposer
    extends Composer<_$AppDatabase, $ModelsTable> {
  $$ModelsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get rowId => $composableBuilder(
    column: $table.rowId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get providerSlug => $composableBuilder(
    column: $table.providerSlug,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get providerName => $composableBuilder(
    column: $table.providerName,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get displayName => $composableBuilder(
    column: $table.displayName,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get detailPath => $composableBuilder(
    column: $table.detailPath,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get score => $composableBuilder(
    column: $table.score,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get contextTokens => $composableBuilder(
    column: $table.contextTokens,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get modalities => $composableBuilder(
    column: $table.modalities,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get rateLimitText => $composableBuilder(
    column: $table.rateLimitText,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get noCreditCard => $composableBuilder(
    column: $table.noCreditCard,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get verified => $composableBuilder(
    column: $table.verified,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get free => $composableBuilder(
    column: $table.free,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get releasedAt => $composableBuilder(
    column: $table.releasedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get statusText => $composableBuilder(
    column: $table.statusText,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$ModelsTableAnnotationComposer
    extends Composer<_$AppDatabase, $ModelsTable> {
  $$ModelsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get rowId =>
      $composableBuilder(column: $table.rowId, builder: (column) => column);

  GeneratedColumn<String> get providerSlug => $composableBuilder(
    column: $table.providerSlug,
    builder: (column) => column,
  );

  GeneratedColumn<String> get providerName => $composableBuilder(
    column: $table.providerName,
    builder: (column) => column,
  );

  GeneratedColumn<String> get displayName => $composableBuilder(
    column: $table.displayName,
    builder: (column) => column,
  );

  GeneratedColumn<String> get detailPath => $composableBuilder(
    column: $table.detailPath,
    builder: (column) => column,
  );

  GeneratedColumn<int> get score =>
      $composableBuilder(column: $table.score, builder: (column) => column);

  GeneratedColumn<int> get contextTokens => $composableBuilder(
    column: $table.contextTokens,
    builder: (column) => column,
  );

  GeneratedColumn<String> get modalities => $composableBuilder(
    column: $table.modalities,
    builder: (column) => column,
  );

  GeneratedColumn<String> get rateLimitText => $composableBuilder(
    column: $table.rateLimitText,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get noCreditCard => $composableBuilder(
    column: $table.noCreditCard,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get verified =>
      $composableBuilder(column: $table.verified, builder: (column) => column);

  GeneratedColumn<bool> get free =>
      $composableBuilder(column: $table.free, builder: (column) => column);

  GeneratedColumn<DateTime> get releasedAt => $composableBuilder(
    column: $table.releasedAt,
    builder: (column) => column,
  );

  GeneratedColumn<String> get statusText => $composableBuilder(
    column: $table.statusText,
    builder: (column) => column,
  );
}

class $$ModelsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $ModelsTable,
          ModelRow,
          $$ModelsTableFilterComposer,
          $$ModelsTableOrderingComposer,
          $$ModelsTableAnnotationComposer,
          $$ModelsTableCreateCompanionBuilder,
          $$ModelsTableUpdateCompanionBuilder,
          (ModelRow, BaseReferences<_$AppDatabase, $ModelsTable, ModelRow>),
          ModelRow,
          PrefetchHooks Function()
        > {
  $$ModelsTableTableManager(_$AppDatabase db, $ModelsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$ModelsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$ModelsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$ModelsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> rowId = const Value.absent(),
                Value<String> providerSlug = const Value.absent(),
                Value<String> providerName = const Value.absent(),
                Value<String> displayName = const Value.absent(),
                Value<String> detailPath = const Value.absent(),
                Value<int?> score = const Value.absent(),
                Value<int?> contextTokens = const Value.absent(),
                Value<String> modalities = const Value.absent(),
                Value<String?> rateLimitText = const Value.absent(),
                Value<bool> noCreditCard = const Value.absent(),
                Value<bool> verified = const Value.absent(),
                Value<bool> free = const Value.absent(),
                Value<DateTime?> releasedAt = const Value.absent(),
                Value<String> statusText = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => ModelsCompanion(
                rowId: rowId,
                providerSlug: providerSlug,
                providerName: providerName,
                displayName: displayName,
                detailPath: detailPath,
                score: score,
                contextTokens: contextTokens,
                modalities: modalities,
                rateLimitText: rateLimitText,
                noCreditCard: noCreditCard,
                verified: verified,
                free: free,
                releasedAt: releasedAt,
                statusText: statusText,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String rowId,
                required String providerSlug,
                required String providerName,
                required String displayName,
                required String detailPath,
                Value<int?> score = const Value.absent(),
                Value<int?> contextTokens = const Value.absent(),
                required String modalities,
                Value<String?> rateLimitText = const Value.absent(),
                required bool noCreditCard,
                required bool verified,
                required bool free,
                Value<DateTime?> releasedAt = const Value.absent(),
                required String statusText,
                Value<int> rowid = const Value.absent(),
              }) => ModelsCompanion.insert(
                rowId: rowId,
                providerSlug: providerSlug,
                providerName: providerName,
                displayName: displayName,
                detailPath: detailPath,
                score: score,
                contextTokens: contextTokens,
                modalities: modalities,
                rateLimitText: rateLimitText,
                noCreditCard: noCreditCard,
                verified: verified,
                free: free,
                releasedAt: releasedAt,
                statusText: statusText,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$ModelsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $ModelsTable,
      ModelRow,
      $$ModelsTableFilterComposer,
      $$ModelsTableOrderingComposer,
      $$ModelsTableAnnotationComposer,
      $$ModelsTableCreateCompanionBuilder,
      $$ModelsTableUpdateCompanionBuilder,
      (ModelRow, BaseReferences<_$AppDatabase, $ModelsTable, ModelRow>),
      ModelRow,
      PrefetchHooks Function()
    >;
typedef $$ProbesTableCreateCompanionBuilder =
    ProbesCompanion Function({
      Value<int> id,
      required String rowId,
      required bool ok,
      required String message,
      required int latencyMs,
      required DateTime probedAt,
      Value<String?> stage,
      Value<String?> technicalDetail,
    });
typedef $$ProbesTableUpdateCompanionBuilder =
    ProbesCompanion Function({
      Value<int> id,
      Value<String> rowId,
      Value<bool> ok,
      Value<String> message,
      Value<int> latencyMs,
      Value<DateTime> probedAt,
      Value<String?> stage,
      Value<String?> technicalDetail,
    });

class $$ProbesTableFilterComposer
    extends Composer<_$AppDatabase, $ProbesTable> {
  $$ProbesTableFilterComposer({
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

  ColumnFilters<String> get rowId => $composableBuilder(
    column: $table.rowId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get ok => $composableBuilder(
    column: $table.ok,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get message => $composableBuilder(
    column: $table.message,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get latencyMs => $composableBuilder(
    column: $table.latencyMs,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get probedAt => $composableBuilder(
    column: $table.probedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get stage => $composableBuilder(
    column: $table.stage,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get technicalDetail => $composableBuilder(
    column: $table.technicalDetail,
    builder: (column) => ColumnFilters(column),
  );
}

class $$ProbesTableOrderingComposer
    extends Composer<_$AppDatabase, $ProbesTable> {
  $$ProbesTableOrderingComposer({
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

  ColumnOrderings<String> get rowId => $composableBuilder(
    column: $table.rowId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get ok => $composableBuilder(
    column: $table.ok,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get message => $composableBuilder(
    column: $table.message,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get latencyMs => $composableBuilder(
    column: $table.latencyMs,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get probedAt => $composableBuilder(
    column: $table.probedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get stage => $composableBuilder(
    column: $table.stage,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get technicalDetail => $composableBuilder(
    column: $table.technicalDetail,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$ProbesTableAnnotationComposer
    extends Composer<_$AppDatabase, $ProbesTable> {
  $$ProbesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get rowId =>
      $composableBuilder(column: $table.rowId, builder: (column) => column);

  GeneratedColumn<bool> get ok =>
      $composableBuilder(column: $table.ok, builder: (column) => column);

  GeneratedColumn<String> get message =>
      $composableBuilder(column: $table.message, builder: (column) => column);

  GeneratedColumn<int> get latencyMs =>
      $composableBuilder(column: $table.latencyMs, builder: (column) => column);

  GeneratedColumn<DateTime> get probedAt =>
      $composableBuilder(column: $table.probedAt, builder: (column) => column);

  GeneratedColumn<String> get stage =>
      $composableBuilder(column: $table.stage, builder: (column) => column);

  GeneratedColumn<String> get technicalDetail => $composableBuilder(
    column: $table.technicalDetail,
    builder: (column) => column,
  );
}

class $$ProbesTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $ProbesTable,
          ProbeRow,
          $$ProbesTableFilterComposer,
          $$ProbesTableOrderingComposer,
          $$ProbesTableAnnotationComposer,
          $$ProbesTableCreateCompanionBuilder,
          $$ProbesTableUpdateCompanionBuilder,
          (ProbeRow, BaseReferences<_$AppDatabase, $ProbesTable, ProbeRow>),
          ProbeRow,
          PrefetchHooks Function()
        > {
  $$ProbesTableTableManager(_$AppDatabase db, $ProbesTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$ProbesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$ProbesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$ProbesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<String> rowId = const Value.absent(),
                Value<bool> ok = const Value.absent(),
                Value<String> message = const Value.absent(),
                Value<int> latencyMs = const Value.absent(),
                Value<DateTime> probedAt = const Value.absent(),
                Value<String?> stage = const Value.absent(),
                Value<String?> technicalDetail = const Value.absent(),
              }) => ProbesCompanion(
                id: id,
                rowId: rowId,
                ok: ok,
                message: message,
                latencyMs: latencyMs,
                probedAt: probedAt,
                stage: stage,
                technicalDetail: technicalDetail,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required String rowId,
                required bool ok,
                required String message,
                required int latencyMs,
                required DateTime probedAt,
                Value<String?> stage = const Value.absent(),
                Value<String?> technicalDetail = const Value.absent(),
              }) => ProbesCompanion.insert(
                id: id,
                rowId: rowId,
                ok: ok,
                message: message,
                latencyMs: latencyMs,
                probedAt: probedAt,
                stage: stage,
                technicalDetail: technicalDetail,
              ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$ProbesTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $ProbesTable,
      ProbeRow,
      $$ProbesTableFilterComposer,
      $$ProbesTableOrderingComposer,
      $$ProbesTableAnnotationComposer,
      $$ProbesTableCreateCompanionBuilder,
      $$ProbesTableUpdateCompanionBuilder,
      (ProbeRow, BaseReferences<_$AppDatabase, $ProbesTable, ProbeRow>),
      ProbeRow,
      PrefetchHooks Function()
    >;
typedef $$MetaTableCreateCompanionBuilder =
    MetaCompanion Function({
      required String key,
      required String value,
      Value<int> rowid,
    });
typedef $$MetaTableUpdateCompanionBuilder =
    MetaCompanion Function({
      Value<String> key,
      Value<String> value,
      Value<int> rowid,
    });

class $$MetaTableFilterComposer extends Composer<_$AppDatabase, $MetaTable> {
  $$MetaTableFilterComposer({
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

class $$MetaTableOrderingComposer extends Composer<_$AppDatabase, $MetaTable> {
  $$MetaTableOrderingComposer({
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

class $$MetaTableAnnotationComposer
    extends Composer<_$AppDatabase, $MetaTable> {
  $$MetaTableAnnotationComposer({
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

class $$MetaTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $MetaTable,
          MetaRow,
          $$MetaTableFilterComposer,
          $$MetaTableOrderingComposer,
          $$MetaTableAnnotationComposer,
          $$MetaTableCreateCompanionBuilder,
          $$MetaTableUpdateCompanionBuilder,
          (MetaRow, BaseReferences<_$AppDatabase, $MetaTable, MetaRow>),
          MetaRow,
          PrefetchHooks Function()
        > {
  $$MetaTableTableManager(_$AppDatabase db, $MetaTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$MetaTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$MetaTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$MetaTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> key = const Value.absent(),
                Value<String> value = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => MetaCompanion(key: key, value: value, rowid: rowid),
          createCompanionCallback:
              ({
                required String key,
                required String value,
                Value<int> rowid = const Value.absent(),
              }) => MetaCompanion.insert(key: key, value: value, rowid: rowid),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$MetaTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $MetaTable,
      MetaRow,
      $$MetaTableFilterComposer,
      $$MetaTableOrderingComposer,
      $$MetaTableAnnotationComposer,
      $$MetaTableCreateCompanionBuilder,
      $$MetaTableUpdateCompanionBuilder,
      (MetaRow, BaseReferences<_$AppDatabase, $MetaTable, MetaRow>),
      MetaRow,
      PrefetchHooks Function()
    >;
typedef $$ModelDetailsTableCreateCompanionBuilder =
    ModelDetailsCompanion Function({
      required String detailUrl,
      required String modelId,
      required String baseUrl,
      required String apiFormat,
      required DateTime fetchedAt,
      Value<int> rowid,
    });
typedef $$ModelDetailsTableUpdateCompanionBuilder =
    ModelDetailsCompanion Function({
      Value<String> detailUrl,
      Value<String> modelId,
      Value<String> baseUrl,
      Value<String> apiFormat,
      Value<DateTime> fetchedAt,
      Value<int> rowid,
    });

class $$ModelDetailsTableFilterComposer
    extends Composer<_$AppDatabase, $ModelDetailsTable> {
  $$ModelDetailsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get detailUrl => $composableBuilder(
    column: $table.detailUrl,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get modelId => $composableBuilder(
    column: $table.modelId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get baseUrl => $composableBuilder(
    column: $table.baseUrl,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get apiFormat => $composableBuilder(
    column: $table.apiFormat,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get fetchedAt => $composableBuilder(
    column: $table.fetchedAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $$ModelDetailsTableOrderingComposer
    extends Composer<_$AppDatabase, $ModelDetailsTable> {
  $$ModelDetailsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get detailUrl => $composableBuilder(
    column: $table.detailUrl,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get modelId => $composableBuilder(
    column: $table.modelId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get baseUrl => $composableBuilder(
    column: $table.baseUrl,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get apiFormat => $composableBuilder(
    column: $table.apiFormat,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get fetchedAt => $composableBuilder(
    column: $table.fetchedAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$ModelDetailsTableAnnotationComposer
    extends Composer<_$AppDatabase, $ModelDetailsTable> {
  $$ModelDetailsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get detailUrl =>
      $composableBuilder(column: $table.detailUrl, builder: (column) => column);

  GeneratedColumn<String> get modelId =>
      $composableBuilder(column: $table.modelId, builder: (column) => column);

  GeneratedColumn<String> get baseUrl =>
      $composableBuilder(column: $table.baseUrl, builder: (column) => column);

  GeneratedColumn<String> get apiFormat =>
      $composableBuilder(column: $table.apiFormat, builder: (column) => column);

  GeneratedColumn<DateTime> get fetchedAt =>
      $composableBuilder(column: $table.fetchedAt, builder: (column) => column);
}

class $$ModelDetailsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $ModelDetailsTable,
          ModelDetailRow,
          $$ModelDetailsTableFilterComposer,
          $$ModelDetailsTableOrderingComposer,
          $$ModelDetailsTableAnnotationComposer,
          $$ModelDetailsTableCreateCompanionBuilder,
          $$ModelDetailsTableUpdateCompanionBuilder,
          (
            ModelDetailRow,
            BaseReferences<_$AppDatabase, $ModelDetailsTable, ModelDetailRow>,
          ),
          ModelDetailRow,
          PrefetchHooks Function()
        > {
  $$ModelDetailsTableTableManager(_$AppDatabase db, $ModelDetailsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$ModelDetailsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$ModelDetailsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$ModelDetailsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> detailUrl = const Value.absent(),
                Value<String> modelId = const Value.absent(),
                Value<String> baseUrl = const Value.absent(),
                Value<String> apiFormat = const Value.absent(),
                Value<DateTime> fetchedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => ModelDetailsCompanion(
                detailUrl: detailUrl,
                modelId: modelId,
                baseUrl: baseUrl,
                apiFormat: apiFormat,
                fetchedAt: fetchedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String detailUrl,
                required String modelId,
                required String baseUrl,
                required String apiFormat,
                required DateTime fetchedAt,
                Value<int> rowid = const Value.absent(),
              }) => ModelDetailsCompanion.insert(
                detailUrl: detailUrl,
                modelId: modelId,
                baseUrl: baseUrl,
                apiFormat: apiFormat,
                fetchedAt: fetchedAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$ModelDetailsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $ModelDetailsTable,
      ModelDetailRow,
      $$ModelDetailsTableFilterComposer,
      $$ModelDetailsTableOrderingComposer,
      $$ModelDetailsTableAnnotationComposer,
      $$ModelDetailsTableCreateCompanionBuilder,
      $$ModelDetailsTableUpdateCompanionBuilder,
      (
        ModelDetailRow,
        BaseReferences<_$AppDatabase, $ModelDetailsTable, ModelDetailRow>,
      ),
      ModelDetailRow,
      PrefetchHooks Function()
    >;
typedef $$FavoritesTableCreateCompanionBuilder =
    FavoritesCompanion Function({
      required String rowId,
      required DateTime addedAt,
      Value<int> rowid,
    });
typedef $$FavoritesTableUpdateCompanionBuilder =
    FavoritesCompanion Function({
      Value<String> rowId,
      Value<DateTime> addedAt,
      Value<int> rowid,
    });

class $$FavoritesTableFilterComposer
    extends Composer<_$AppDatabase, $FavoritesTable> {
  $$FavoritesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get rowId => $composableBuilder(
    column: $table.rowId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get addedAt => $composableBuilder(
    column: $table.addedAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $$FavoritesTableOrderingComposer
    extends Composer<_$AppDatabase, $FavoritesTable> {
  $$FavoritesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get rowId => $composableBuilder(
    column: $table.rowId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get addedAt => $composableBuilder(
    column: $table.addedAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$FavoritesTableAnnotationComposer
    extends Composer<_$AppDatabase, $FavoritesTable> {
  $$FavoritesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get rowId =>
      $composableBuilder(column: $table.rowId, builder: (column) => column);

  GeneratedColumn<DateTime> get addedAt =>
      $composableBuilder(column: $table.addedAt, builder: (column) => column);
}

class $$FavoritesTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $FavoritesTable,
          FavoriteRow,
          $$FavoritesTableFilterComposer,
          $$FavoritesTableOrderingComposer,
          $$FavoritesTableAnnotationComposer,
          $$FavoritesTableCreateCompanionBuilder,
          $$FavoritesTableUpdateCompanionBuilder,
          (
            FavoriteRow,
            BaseReferences<_$AppDatabase, $FavoritesTable, FavoriteRow>,
          ),
          FavoriteRow,
          PrefetchHooks Function()
        > {
  $$FavoritesTableTableManager(_$AppDatabase db, $FavoritesTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$FavoritesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$FavoritesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$FavoritesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> rowId = const Value.absent(),
                Value<DateTime> addedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => FavoritesCompanion(
                rowId: rowId,
                addedAt: addedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String rowId,
                required DateTime addedAt,
                Value<int> rowid = const Value.absent(),
              }) => FavoritesCompanion.insert(
                rowId: rowId,
                addedAt: addedAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$FavoritesTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $FavoritesTable,
      FavoriteRow,
      $$FavoritesTableFilterComposer,
      $$FavoritesTableOrderingComposer,
      $$FavoritesTableAnnotationComposer,
      $$FavoritesTableCreateCompanionBuilder,
      $$FavoritesTableUpdateCompanionBuilder,
      (
        FavoriteRow,
        BaseReferences<_$AppDatabase, $FavoritesTable, FavoriteRow>,
      ),
      FavoriteRow,
      PrefetchHooks Function()
    >;
typedef $$LiveModelsTableCreateCompanionBuilder =
    LiveModelsCompanion Function({
      required String providerSlug,
      required String modelId,
      required bool ok,
      required int latencyMs,
      required DateTime probedAt,
      required int codingRank,
      required String rankSource,
      Value<int?> pickOrder,
      Value<int> rowid,
    });
typedef $$LiveModelsTableUpdateCompanionBuilder =
    LiveModelsCompanion Function({
      Value<String> providerSlug,
      Value<String> modelId,
      Value<bool> ok,
      Value<int> latencyMs,
      Value<DateTime> probedAt,
      Value<int> codingRank,
      Value<String> rankSource,
      Value<int?> pickOrder,
      Value<int> rowid,
    });

class $$LiveModelsTableFilterComposer
    extends Composer<_$AppDatabase, $LiveModelsTable> {
  $$LiveModelsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get providerSlug => $composableBuilder(
    column: $table.providerSlug,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get modelId => $composableBuilder(
    column: $table.modelId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get ok => $composableBuilder(
    column: $table.ok,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get latencyMs => $composableBuilder(
    column: $table.latencyMs,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get probedAt => $composableBuilder(
    column: $table.probedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get codingRank => $composableBuilder(
    column: $table.codingRank,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get rankSource => $composableBuilder(
    column: $table.rankSource,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get pickOrder => $composableBuilder(
    column: $table.pickOrder,
    builder: (column) => ColumnFilters(column),
  );
}

class $$LiveModelsTableOrderingComposer
    extends Composer<_$AppDatabase, $LiveModelsTable> {
  $$LiveModelsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get providerSlug => $composableBuilder(
    column: $table.providerSlug,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get modelId => $composableBuilder(
    column: $table.modelId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get ok => $composableBuilder(
    column: $table.ok,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get latencyMs => $composableBuilder(
    column: $table.latencyMs,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get probedAt => $composableBuilder(
    column: $table.probedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get codingRank => $composableBuilder(
    column: $table.codingRank,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get rankSource => $composableBuilder(
    column: $table.rankSource,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get pickOrder => $composableBuilder(
    column: $table.pickOrder,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$LiveModelsTableAnnotationComposer
    extends Composer<_$AppDatabase, $LiveModelsTable> {
  $$LiveModelsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get providerSlug => $composableBuilder(
    column: $table.providerSlug,
    builder: (column) => column,
  );

  GeneratedColumn<String> get modelId =>
      $composableBuilder(column: $table.modelId, builder: (column) => column);

  GeneratedColumn<bool> get ok =>
      $composableBuilder(column: $table.ok, builder: (column) => column);

  GeneratedColumn<int> get latencyMs =>
      $composableBuilder(column: $table.latencyMs, builder: (column) => column);

  GeneratedColumn<DateTime> get probedAt =>
      $composableBuilder(column: $table.probedAt, builder: (column) => column);

  GeneratedColumn<int> get codingRank => $composableBuilder(
    column: $table.codingRank,
    builder: (column) => column,
  );

  GeneratedColumn<String> get rankSource => $composableBuilder(
    column: $table.rankSource,
    builder: (column) => column,
  );

  GeneratedColumn<int> get pickOrder =>
      $composableBuilder(column: $table.pickOrder, builder: (column) => column);
}

class $$LiveModelsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $LiveModelsTable,
          LiveModelRow,
          $$LiveModelsTableFilterComposer,
          $$LiveModelsTableOrderingComposer,
          $$LiveModelsTableAnnotationComposer,
          $$LiveModelsTableCreateCompanionBuilder,
          $$LiveModelsTableUpdateCompanionBuilder,
          (
            LiveModelRow,
            BaseReferences<_$AppDatabase, $LiveModelsTable, LiveModelRow>,
          ),
          LiveModelRow,
          PrefetchHooks Function()
        > {
  $$LiveModelsTableTableManager(_$AppDatabase db, $LiveModelsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$LiveModelsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$LiveModelsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$LiveModelsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> providerSlug = const Value.absent(),
                Value<String> modelId = const Value.absent(),
                Value<bool> ok = const Value.absent(),
                Value<int> latencyMs = const Value.absent(),
                Value<DateTime> probedAt = const Value.absent(),
                Value<int> codingRank = const Value.absent(),
                Value<String> rankSource = const Value.absent(),
                Value<int?> pickOrder = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => LiveModelsCompanion(
                providerSlug: providerSlug,
                modelId: modelId,
                ok: ok,
                latencyMs: latencyMs,
                probedAt: probedAt,
                codingRank: codingRank,
                rankSource: rankSource,
                pickOrder: pickOrder,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String providerSlug,
                required String modelId,
                required bool ok,
                required int latencyMs,
                required DateTime probedAt,
                required int codingRank,
                required String rankSource,
                Value<int?> pickOrder = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => LiveModelsCompanion.insert(
                providerSlug: providerSlug,
                modelId: modelId,
                ok: ok,
                latencyMs: latencyMs,
                probedAt: probedAt,
                codingRank: codingRank,
                rankSource: rankSource,
                pickOrder: pickOrder,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$LiveModelsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $LiveModelsTable,
      LiveModelRow,
      $$LiveModelsTableFilterComposer,
      $$LiveModelsTableOrderingComposer,
      $$LiveModelsTableAnnotationComposer,
      $$LiveModelsTableCreateCompanionBuilder,
      $$LiveModelsTableUpdateCompanionBuilder,
      (
        LiveModelRow,
        BaseReferences<_$AppDatabase, $LiveModelsTable, LiveModelRow>,
      ),
      LiveModelRow,
      PrefetchHooks Function()
    >;
typedef $$ProviderOverridesTableCreateCompanionBuilder =
    ProviderOverridesCompanion Function({
      required String slug,
      required String baseUrl,
      Value<int> rowid,
    });
typedef $$ProviderOverridesTableUpdateCompanionBuilder =
    ProviderOverridesCompanion Function({
      Value<String> slug,
      Value<String> baseUrl,
      Value<int> rowid,
    });

class $$ProviderOverridesTableFilterComposer
    extends Composer<_$AppDatabase, $ProviderOverridesTable> {
  $$ProviderOverridesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get slug => $composableBuilder(
    column: $table.slug,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get baseUrl => $composableBuilder(
    column: $table.baseUrl,
    builder: (column) => ColumnFilters(column),
  );
}

class $$ProviderOverridesTableOrderingComposer
    extends Composer<_$AppDatabase, $ProviderOverridesTable> {
  $$ProviderOverridesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get slug => $composableBuilder(
    column: $table.slug,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get baseUrl => $composableBuilder(
    column: $table.baseUrl,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$ProviderOverridesTableAnnotationComposer
    extends Composer<_$AppDatabase, $ProviderOverridesTable> {
  $$ProviderOverridesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get slug =>
      $composableBuilder(column: $table.slug, builder: (column) => column);

  GeneratedColumn<String> get baseUrl =>
      $composableBuilder(column: $table.baseUrl, builder: (column) => column);
}

class $$ProviderOverridesTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $ProviderOverridesTable,
          ProviderOverrideRow,
          $$ProviderOverridesTableFilterComposer,
          $$ProviderOverridesTableOrderingComposer,
          $$ProviderOverridesTableAnnotationComposer,
          $$ProviderOverridesTableCreateCompanionBuilder,
          $$ProviderOverridesTableUpdateCompanionBuilder,
          (
            ProviderOverrideRow,
            BaseReferences<
              _$AppDatabase,
              $ProviderOverridesTable,
              ProviderOverrideRow
            >,
          ),
          ProviderOverrideRow,
          PrefetchHooks Function()
        > {
  $$ProviderOverridesTableTableManager(
    _$AppDatabase db,
    $ProviderOverridesTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$ProviderOverridesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$ProviderOverridesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$ProviderOverridesTableAnnotationComposer(
                $db: db,
                $table: table,
              ),
          updateCompanionCallback:
              ({
                Value<String> slug = const Value.absent(),
                Value<String> baseUrl = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => ProviderOverridesCompanion(
                slug: slug,
                baseUrl: baseUrl,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String slug,
                required String baseUrl,
                Value<int> rowid = const Value.absent(),
              }) => ProviderOverridesCompanion.insert(
                slug: slug,
                baseUrl: baseUrl,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$ProviderOverridesTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $ProviderOverridesTable,
      ProviderOverrideRow,
      $$ProviderOverridesTableFilterComposer,
      $$ProviderOverridesTableOrderingComposer,
      $$ProviderOverridesTableAnnotationComposer,
      $$ProviderOverridesTableCreateCompanionBuilder,
      $$ProviderOverridesTableUpdateCompanionBuilder,
      (
        ProviderOverrideRow,
        BaseReferences<
          _$AppDatabase,
          $ProviderOverridesTable,
          ProviderOverrideRow
        >,
      ),
      ProviderOverrideRow,
      PrefetchHooks Function()
    >;
typedef $$CustomProvidersTableCreateCompanionBuilder =
    CustomProvidersCompanion Function({
      required String slug,
      required String name,
      required String baseUrl,
      required String apiFormat,
      required String modelIds,
      Value<String?> authHeader,
      Value<bool> requiresKey,
      required DateTime createdAt,
      Value<int> rowid,
    });
typedef $$CustomProvidersTableUpdateCompanionBuilder =
    CustomProvidersCompanion Function({
      Value<String> slug,
      Value<String> name,
      Value<String> baseUrl,
      Value<String> apiFormat,
      Value<String> modelIds,
      Value<String?> authHeader,
      Value<bool> requiresKey,
      Value<DateTime> createdAt,
      Value<int> rowid,
    });

class $$CustomProvidersTableFilterComposer
    extends Composer<_$AppDatabase, $CustomProvidersTable> {
  $$CustomProvidersTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get slug => $composableBuilder(
    column: $table.slug,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get baseUrl => $composableBuilder(
    column: $table.baseUrl,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get apiFormat => $composableBuilder(
    column: $table.apiFormat,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get modelIds => $composableBuilder(
    column: $table.modelIds,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get authHeader => $composableBuilder(
    column: $table.authHeader,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get requiresKey => $composableBuilder(
    column: $table.requiresKey,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $$CustomProvidersTableOrderingComposer
    extends Composer<_$AppDatabase, $CustomProvidersTable> {
  $$CustomProvidersTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get slug => $composableBuilder(
    column: $table.slug,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get baseUrl => $composableBuilder(
    column: $table.baseUrl,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get apiFormat => $composableBuilder(
    column: $table.apiFormat,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get modelIds => $composableBuilder(
    column: $table.modelIds,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get authHeader => $composableBuilder(
    column: $table.authHeader,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get requiresKey => $composableBuilder(
    column: $table.requiresKey,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$CustomProvidersTableAnnotationComposer
    extends Composer<_$AppDatabase, $CustomProvidersTable> {
  $$CustomProvidersTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get slug =>
      $composableBuilder(column: $table.slug, builder: (column) => column);

  GeneratedColumn<String> get name =>
      $composableBuilder(column: $table.name, builder: (column) => column);

  GeneratedColumn<String> get baseUrl =>
      $composableBuilder(column: $table.baseUrl, builder: (column) => column);

  GeneratedColumn<String> get apiFormat =>
      $composableBuilder(column: $table.apiFormat, builder: (column) => column);

  GeneratedColumn<String> get modelIds =>
      $composableBuilder(column: $table.modelIds, builder: (column) => column);

  GeneratedColumn<String> get authHeader => $composableBuilder(
    column: $table.authHeader,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get requiresKey => $composableBuilder(
    column: $table.requiresKey,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);
}

class $$CustomProvidersTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $CustomProvidersTable,
          CustomProviderRow,
          $$CustomProvidersTableFilterComposer,
          $$CustomProvidersTableOrderingComposer,
          $$CustomProvidersTableAnnotationComposer,
          $$CustomProvidersTableCreateCompanionBuilder,
          $$CustomProvidersTableUpdateCompanionBuilder,
          (
            CustomProviderRow,
            BaseReferences<
              _$AppDatabase,
              $CustomProvidersTable,
              CustomProviderRow
            >,
          ),
          CustomProviderRow,
          PrefetchHooks Function()
        > {
  $$CustomProvidersTableTableManager(
    _$AppDatabase db,
    $CustomProvidersTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$CustomProvidersTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$CustomProvidersTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$CustomProvidersTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> slug = const Value.absent(),
                Value<String> name = const Value.absent(),
                Value<String> baseUrl = const Value.absent(),
                Value<String> apiFormat = const Value.absent(),
                Value<String> modelIds = const Value.absent(),
                Value<String?> authHeader = const Value.absent(),
                Value<bool> requiresKey = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => CustomProvidersCompanion(
                slug: slug,
                name: name,
                baseUrl: baseUrl,
                apiFormat: apiFormat,
                modelIds: modelIds,
                authHeader: authHeader,
                requiresKey: requiresKey,
                createdAt: createdAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String slug,
                required String name,
                required String baseUrl,
                required String apiFormat,
                required String modelIds,
                Value<String?> authHeader = const Value.absent(),
                Value<bool> requiresKey = const Value.absent(),
                required DateTime createdAt,
                Value<int> rowid = const Value.absent(),
              }) => CustomProvidersCompanion.insert(
                slug: slug,
                name: name,
                baseUrl: baseUrl,
                apiFormat: apiFormat,
                modelIds: modelIds,
                authHeader: authHeader,
                requiresKey: requiresKey,
                createdAt: createdAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$CustomProvidersTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $CustomProvidersTable,
      CustomProviderRow,
      $$CustomProvidersTableFilterComposer,
      $$CustomProvidersTableOrderingComposer,
      $$CustomProvidersTableAnnotationComposer,
      $$CustomProvidersTableCreateCompanionBuilder,
      $$CustomProvidersTableUpdateCompanionBuilder,
      (
        CustomProviderRow,
        BaseReferences<_$AppDatabase, $CustomProvidersTable, CustomProviderRow>,
      ),
      CustomProviderRow,
      PrefetchHooks Function()
    >;
typedef $$CapabilityResultsTableCreateCompanionBuilder =
    CapabilityResultsCompanion Function({
      required String rowId,
      required String capability,
      required bool ok,
      required DateTime probedAt,
      Value<String?> detail,
      Value<int> rowid,
    });
typedef $$CapabilityResultsTableUpdateCompanionBuilder =
    CapabilityResultsCompanion Function({
      Value<String> rowId,
      Value<String> capability,
      Value<bool> ok,
      Value<DateTime> probedAt,
      Value<String?> detail,
      Value<int> rowid,
    });

class $$CapabilityResultsTableFilterComposer
    extends Composer<_$AppDatabase, $CapabilityResultsTable> {
  $$CapabilityResultsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get rowId => $composableBuilder(
    column: $table.rowId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get capability => $composableBuilder(
    column: $table.capability,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get ok => $composableBuilder(
    column: $table.ok,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get probedAt => $composableBuilder(
    column: $table.probedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get detail => $composableBuilder(
    column: $table.detail,
    builder: (column) => ColumnFilters(column),
  );
}

class $$CapabilityResultsTableOrderingComposer
    extends Composer<_$AppDatabase, $CapabilityResultsTable> {
  $$CapabilityResultsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get rowId => $composableBuilder(
    column: $table.rowId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get capability => $composableBuilder(
    column: $table.capability,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get ok => $composableBuilder(
    column: $table.ok,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get probedAt => $composableBuilder(
    column: $table.probedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get detail => $composableBuilder(
    column: $table.detail,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$CapabilityResultsTableAnnotationComposer
    extends Composer<_$AppDatabase, $CapabilityResultsTable> {
  $$CapabilityResultsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get rowId =>
      $composableBuilder(column: $table.rowId, builder: (column) => column);

  GeneratedColumn<String> get capability => $composableBuilder(
    column: $table.capability,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get ok =>
      $composableBuilder(column: $table.ok, builder: (column) => column);

  GeneratedColumn<DateTime> get probedAt =>
      $composableBuilder(column: $table.probedAt, builder: (column) => column);

  GeneratedColumn<String> get detail =>
      $composableBuilder(column: $table.detail, builder: (column) => column);
}

class $$CapabilityResultsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $CapabilityResultsTable,
          CapabilityResultRow,
          $$CapabilityResultsTableFilterComposer,
          $$CapabilityResultsTableOrderingComposer,
          $$CapabilityResultsTableAnnotationComposer,
          $$CapabilityResultsTableCreateCompanionBuilder,
          $$CapabilityResultsTableUpdateCompanionBuilder,
          (
            CapabilityResultRow,
            BaseReferences<
              _$AppDatabase,
              $CapabilityResultsTable,
              CapabilityResultRow
            >,
          ),
          CapabilityResultRow,
          PrefetchHooks Function()
        > {
  $$CapabilityResultsTableTableManager(
    _$AppDatabase db,
    $CapabilityResultsTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$CapabilityResultsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$CapabilityResultsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$CapabilityResultsTableAnnotationComposer(
                $db: db,
                $table: table,
              ),
          updateCompanionCallback:
              ({
                Value<String> rowId = const Value.absent(),
                Value<String> capability = const Value.absent(),
                Value<bool> ok = const Value.absent(),
                Value<DateTime> probedAt = const Value.absent(),
                Value<String?> detail = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => CapabilityResultsCompanion(
                rowId: rowId,
                capability: capability,
                ok: ok,
                probedAt: probedAt,
                detail: detail,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String rowId,
                required String capability,
                required bool ok,
                required DateTime probedAt,
                Value<String?> detail = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => CapabilityResultsCompanion.insert(
                rowId: rowId,
                capability: capability,
                ok: ok,
                probedAt: probedAt,
                detail: detail,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$CapabilityResultsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $CapabilityResultsTable,
      CapabilityResultRow,
      $$CapabilityResultsTableFilterComposer,
      $$CapabilityResultsTableOrderingComposer,
      $$CapabilityResultsTableAnnotationComposer,
      $$CapabilityResultsTableCreateCompanionBuilder,
      $$CapabilityResultsTableUpdateCompanionBuilder,
      (
        CapabilityResultRow,
        BaseReferences<
          _$AppDatabase,
          $CapabilityResultsTable,
          CapabilityResultRow
        >,
      ),
      CapabilityResultRow,
      PrefetchHooks Function()
    >;
typedef $$UsageSamplesTableCreateCompanionBuilder =
    UsageSamplesCompanion Function({
      Value<int> id,
      required String providerSlug,
      required DateTime probedAt,
      required int promptTokens,
      required int completionTokens,
      required int totalTokens,
    });
typedef $$UsageSamplesTableUpdateCompanionBuilder =
    UsageSamplesCompanion Function({
      Value<int> id,
      Value<String> providerSlug,
      Value<DateTime> probedAt,
      Value<int> promptTokens,
      Value<int> completionTokens,
      Value<int> totalTokens,
    });

class $$UsageSamplesTableFilterComposer
    extends Composer<_$AppDatabase, $UsageSamplesTable> {
  $$UsageSamplesTableFilterComposer({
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

  ColumnFilters<String> get providerSlug => $composableBuilder(
    column: $table.providerSlug,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get probedAt => $composableBuilder(
    column: $table.probedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get promptTokens => $composableBuilder(
    column: $table.promptTokens,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get completionTokens => $composableBuilder(
    column: $table.completionTokens,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get totalTokens => $composableBuilder(
    column: $table.totalTokens,
    builder: (column) => ColumnFilters(column),
  );
}

class $$UsageSamplesTableOrderingComposer
    extends Composer<_$AppDatabase, $UsageSamplesTable> {
  $$UsageSamplesTableOrderingComposer({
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

  ColumnOrderings<String> get providerSlug => $composableBuilder(
    column: $table.providerSlug,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get probedAt => $composableBuilder(
    column: $table.probedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get promptTokens => $composableBuilder(
    column: $table.promptTokens,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get completionTokens => $composableBuilder(
    column: $table.completionTokens,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get totalTokens => $composableBuilder(
    column: $table.totalTokens,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$UsageSamplesTableAnnotationComposer
    extends Composer<_$AppDatabase, $UsageSamplesTable> {
  $$UsageSamplesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get providerSlug => $composableBuilder(
    column: $table.providerSlug,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get probedAt =>
      $composableBuilder(column: $table.probedAt, builder: (column) => column);

  GeneratedColumn<int> get promptTokens => $composableBuilder(
    column: $table.promptTokens,
    builder: (column) => column,
  );

  GeneratedColumn<int> get completionTokens => $composableBuilder(
    column: $table.completionTokens,
    builder: (column) => column,
  );

  GeneratedColumn<int> get totalTokens => $composableBuilder(
    column: $table.totalTokens,
    builder: (column) => column,
  );
}

class $$UsageSamplesTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $UsageSamplesTable,
          UsageSampleRow,
          $$UsageSamplesTableFilterComposer,
          $$UsageSamplesTableOrderingComposer,
          $$UsageSamplesTableAnnotationComposer,
          $$UsageSamplesTableCreateCompanionBuilder,
          $$UsageSamplesTableUpdateCompanionBuilder,
          (
            UsageSampleRow,
            BaseReferences<_$AppDatabase, $UsageSamplesTable, UsageSampleRow>,
          ),
          UsageSampleRow,
          PrefetchHooks Function()
        > {
  $$UsageSamplesTableTableManager(_$AppDatabase db, $UsageSamplesTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$UsageSamplesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$UsageSamplesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$UsageSamplesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<String> providerSlug = const Value.absent(),
                Value<DateTime> probedAt = const Value.absent(),
                Value<int> promptTokens = const Value.absent(),
                Value<int> completionTokens = const Value.absent(),
                Value<int> totalTokens = const Value.absent(),
              }) => UsageSamplesCompanion(
                id: id,
                providerSlug: providerSlug,
                probedAt: probedAt,
                promptTokens: promptTokens,
                completionTokens: completionTokens,
                totalTokens: totalTokens,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required String providerSlug,
                required DateTime probedAt,
                required int promptTokens,
                required int completionTokens,
                required int totalTokens,
              }) => UsageSamplesCompanion.insert(
                id: id,
                providerSlug: providerSlug,
                probedAt: probedAt,
                promptTokens: promptTokens,
                completionTokens: completionTokens,
                totalTokens: totalTokens,
              ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$UsageSamplesTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $UsageSamplesTable,
      UsageSampleRow,
      $$UsageSamplesTableFilterComposer,
      $$UsageSamplesTableOrderingComposer,
      $$UsageSamplesTableAnnotationComposer,
      $$UsageSamplesTableCreateCompanionBuilder,
      $$UsageSamplesTableUpdateCompanionBuilder,
      (
        UsageSampleRow,
        BaseReferences<_$AppDatabase, $UsageSamplesTable, UsageSampleRow>,
      ),
      UsageSampleRow,
      PrefetchHooks Function()
    >;
typedef $$LiveProbeHistoryTableCreateCompanionBuilder =
    LiveProbeHistoryCompanion Function({
      Value<int> id,
      required String providerSlug,
      required String modelId,
      required bool ok,
      required int latencyMs,
      Value<String?> errorKind,
      required DateTime probedAt,
    });
typedef $$LiveProbeHistoryTableUpdateCompanionBuilder =
    LiveProbeHistoryCompanion Function({
      Value<int> id,
      Value<String> providerSlug,
      Value<String> modelId,
      Value<bool> ok,
      Value<int> latencyMs,
      Value<String?> errorKind,
      Value<DateTime> probedAt,
    });

class $$LiveProbeHistoryTableFilterComposer
    extends Composer<_$AppDatabase, $LiveProbeHistoryTable> {
  $$LiveProbeHistoryTableFilterComposer({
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

  ColumnFilters<String> get providerSlug => $composableBuilder(
    column: $table.providerSlug,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get modelId => $composableBuilder(
    column: $table.modelId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get ok => $composableBuilder(
    column: $table.ok,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get latencyMs => $composableBuilder(
    column: $table.latencyMs,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get errorKind => $composableBuilder(
    column: $table.errorKind,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get probedAt => $composableBuilder(
    column: $table.probedAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $$LiveProbeHistoryTableOrderingComposer
    extends Composer<_$AppDatabase, $LiveProbeHistoryTable> {
  $$LiveProbeHistoryTableOrderingComposer({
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

  ColumnOrderings<String> get providerSlug => $composableBuilder(
    column: $table.providerSlug,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get modelId => $composableBuilder(
    column: $table.modelId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get ok => $composableBuilder(
    column: $table.ok,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get latencyMs => $composableBuilder(
    column: $table.latencyMs,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get errorKind => $composableBuilder(
    column: $table.errorKind,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get probedAt => $composableBuilder(
    column: $table.probedAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$LiveProbeHistoryTableAnnotationComposer
    extends Composer<_$AppDatabase, $LiveProbeHistoryTable> {
  $$LiveProbeHistoryTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get providerSlug => $composableBuilder(
    column: $table.providerSlug,
    builder: (column) => column,
  );

  GeneratedColumn<String> get modelId =>
      $composableBuilder(column: $table.modelId, builder: (column) => column);

  GeneratedColumn<bool> get ok =>
      $composableBuilder(column: $table.ok, builder: (column) => column);

  GeneratedColumn<int> get latencyMs =>
      $composableBuilder(column: $table.latencyMs, builder: (column) => column);

  GeneratedColumn<String> get errorKind =>
      $composableBuilder(column: $table.errorKind, builder: (column) => column);

  GeneratedColumn<DateTime> get probedAt =>
      $composableBuilder(column: $table.probedAt, builder: (column) => column);
}

class $$LiveProbeHistoryTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $LiveProbeHistoryTable,
          LiveProbeHistoryRow,
          $$LiveProbeHistoryTableFilterComposer,
          $$LiveProbeHistoryTableOrderingComposer,
          $$LiveProbeHistoryTableAnnotationComposer,
          $$LiveProbeHistoryTableCreateCompanionBuilder,
          $$LiveProbeHistoryTableUpdateCompanionBuilder,
          (
            LiveProbeHistoryRow,
            BaseReferences<
              _$AppDatabase,
              $LiveProbeHistoryTable,
              LiveProbeHistoryRow
            >,
          ),
          LiveProbeHistoryRow,
          PrefetchHooks Function()
        > {
  $$LiveProbeHistoryTableTableManager(
    _$AppDatabase db,
    $LiveProbeHistoryTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$LiveProbeHistoryTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$LiveProbeHistoryTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$LiveProbeHistoryTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<String> providerSlug = const Value.absent(),
                Value<String> modelId = const Value.absent(),
                Value<bool> ok = const Value.absent(),
                Value<int> latencyMs = const Value.absent(),
                Value<String?> errorKind = const Value.absent(),
                Value<DateTime> probedAt = const Value.absent(),
              }) => LiveProbeHistoryCompanion(
                id: id,
                providerSlug: providerSlug,
                modelId: modelId,
                ok: ok,
                latencyMs: latencyMs,
                errorKind: errorKind,
                probedAt: probedAt,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required String providerSlug,
                required String modelId,
                required bool ok,
                required int latencyMs,
                Value<String?> errorKind = const Value.absent(),
                required DateTime probedAt,
              }) => LiveProbeHistoryCompanion.insert(
                id: id,
                providerSlug: providerSlug,
                modelId: modelId,
                ok: ok,
                latencyMs: latencyMs,
                errorKind: errorKind,
                probedAt: probedAt,
              ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$LiveProbeHistoryTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $LiveProbeHistoryTable,
      LiveProbeHistoryRow,
      $$LiveProbeHistoryTableFilterComposer,
      $$LiveProbeHistoryTableOrderingComposer,
      $$LiveProbeHistoryTableAnnotationComposer,
      $$LiveProbeHistoryTableCreateCompanionBuilder,
      $$LiveProbeHistoryTableUpdateCompanionBuilder,
      (
        LiveProbeHistoryRow,
        BaseReferences<
          _$AppDatabase,
          $LiveProbeHistoryTable,
          LiveProbeHistoryRow
        >,
      ),
      LiveProbeHistoryRow,
      PrefetchHooks Function()
    >;
typedef $$QualityScoresTableCreateCompanionBuilder =
    QualityScoresCompanion Function({
      required String providerSlug,
      required String modelId,
      required double score,
      required int testsPassed,
      required int testsTotal,
      Value<String?> judgeProviderSlug,
      required DateTime evaluatedAt,
      Value<int> rowid,
    });
typedef $$QualityScoresTableUpdateCompanionBuilder =
    QualityScoresCompanion Function({
      Value<String> providerSlug,
      Value<String> modelId,
      Value<double> score,
      Value<int> testsPassed,
      Value<int> testsTotal,
      Value<String?> judgeProviderSlug,
      Value<DateTime> evaluatedAt,
      Value<int> rowid,
    });

class $$QualityScoresTableFilterComposer
    extends Composer<_$AppDatabase, $QualityScoresTable> {
  $$QualityScoresTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get providerSlug => $composableBuilder(
    column: $table.providerSlug,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get modelId => $composableBuilder(
    column: $table.modelId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get score => $composableBuilder(
    column: $table.score,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get testsPassed => $composableBuilder(
    column: $table.testsPassed,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get testsTotal => $composableBuilder(
    column: $table.testsTotal,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get judgeProviderSlug => $composableBuilder(
    column: $table.judgeProviderSlug,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get evaluatedAt => $composableBuilder(
    column: $table.evaluatedAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $$QualityScoresTableOrderingComposer
    extends Composer<_$AppDatabase, $QualityScoresTable> {
  $$QualityScoresTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get providerSlug => $composableBuilder(
    column: $table.providerSlug,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get modelId => $composableBuilder(
    column: $table.modelId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get score => $composableBuilder(
    column: $table.score,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get testsPassed => $composableBuilder(
    column: $table.testsPassed,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get testsTotal => $composableBuilder(
    column: $table.testsTotal,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get judgeProviderSlug => $composableBuilder(
    column: $table.judgeProviderSlug,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get evaluatedAt => $composableBuilder(
    column: $table.evaluatedAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$QualityScoresTableAnnotationComposer
    extends Composer<_$AppDatabase, $QualityScoresTable> {
  $$QualityScoresTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get providerSlug => $composableBuilder(
    column: $table.providerSlug,
    builder: (column) => column,
  );

  GeneratedColumn<String> get modelId =>
      $composableBuilder(column: $table.modelId, builder: (column) => column);

  GeneratedColumn<double> get score =>
      $composableBuilder(column: $table.score, builder: (column) => column);

  GeneratedColumn<int> get testsPassed => $composableBuilder(
    column: $table.testsPassed,
    builder: (column) => column,
  );

  GeneratedColumn<int> get testsTotal => $composableBuilder(
    column: $table.testsTotal,
    builder: (column) => column,
  );

  GeneratedColumn<String> get judgeProviderSlug => $composableBuilder(
    column: $table.judgeProviderSlug,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get evaluatedAt => $composableBuilder(
    column: $table.evaluatedAt,
    builder: (column) => column,
  );
}

class $$QualityScoresTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $QualityScoresTable,
          QualityScoreRow,
          $$QualityScoresTableFilterComposer,
          $$QualityScoresTableOrderingComposer,
          $$QualityScoresTableAnnotationComposer,
          $$QualityScoresTableCreateCompanionBuilder,
          $$QualityScoresTableUpdateCompanionBuilder,
          (
            QualityScoreRow,
            BaseReferences<_$AppDatabase, $QualityScoresTable, QualityScoreRow>,
          ),
          QualityScoreRow,
          PrefetchHooks Function()
        > {
  $$QualityScoresTableTableManager(_$AppDatabase db, $QualityScoresTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$QualityScoresTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$QualityScoresTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$QualityScoresTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> providerSlug = const Value.absent(),
                Value<String> modelId = const Value.absent(),
                Value<double> score = const Value.absent(),
                Value<int> testsPassed = const Value.absent(),
                Value<int> testsTotal = const Value.absent(),
                Value<String?> judgeProviderSlug = const Value.absent(),
                Value<DateTime> evaluatedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => QualityScoresCompanion(
                providerSlug: providerSlug,
                modelId: modelId,
                score: score,
                testsPassed: testsPassed,
                testsTotal: testsTotal,
                judgeProviderSlug: judgeProviderSlug,
                evaluatedAt: evaluatedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String providerSlug,
                required String modelId,
                required double score,
                required int testsPassed,
                required int testsTotal,
                Value<String?> judgeProviderSlug = const Value.absent(),
                required DateTime evaluatedAt,
                Value<int> rowid = const Value.absent(),
              }) => QualityScoresCompanion.insert(
                providerSlug: providerSlug,
                modelId: modelId,
                score: score,
                testsPassed: testsPassed,
                testsTotal: testsTotal,
                judgeProviderSlug: judgeProviderSlug,
                evaluatedAt: evaluatedAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$QualityScoresTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $QualityScoresTable,
      QualityScoreRow,
      $$QualityScoresTableFilterComposer,
      $$QualityScoresTableOrderingComposer,
      $$QualityScoresTableAnnotationComposer,
      $$QualityScoresTableCreateCompanionBuilder,
      $$QualityScoresTableUpdateCompanionBuilder,
      (
        QualityScoreRow,
        BaseReferences<_$AppDatabase, $QualityScoresTable, QualityScoreRow>,
      ),
      QualityScoreRow,
      PrefetchHooks Function()
    >;

class $AppDatabaseManager {
  final _$AppDatabase _db;
  $AppDatabaseManager(this._db);
  $$ProvidersTableTableManager get providers =>
      $$ProvidersTableTableManager(_db, _db.providers);
  $$ModelsTableTableManager get models =>
      $$ModelsTableTableManager(_db, _db.models);
  $$ProbesTableTableManager get probes =>
      $$ProbesTableTableManager(_db, _db.probes);
  $$MetaTableTableManager get meta => $$MetaTableTableManager(_db, _db.meta);
  $$ModelDetailsTableTableManager get modelDetails =>
      $$ModelDetailsTableTableManager(_db, _db.modelDetails);
  $$FavoritesTableTableManager get favorites =>
      $$FavoritesTableTableManager(_db, _db.favorites);
  $$LiveModelsTableTableManager get liveModels =>
      $$LiveModelsTableTableManager(_db, _db.liveModels);
  $$ProviderOverridesTableTableManager get providerOverrides =>
      $$ProviderOverridesTableTableManager(_db, _db.providerOverrides);
  $$CustomProvidersTableTableManager get customProviders =>
      $$CustomProvidersTableTableManager(_db, _db.customProviders);
  $$CapabilityResultsTableTableManager get capabilityResults =>
      $$CapabilityResultsTableTableManager(_db, _db.capabilityResults);
  $$UsageSamplesTableTableManager get usageSamples =>
      $$UsageSamplesTableTableManager(_db, _db.usageSamples);
  $$LiveProbeHistoryTableTableManager get liveProbeHistory =>
      $$LiveProbeHistoryTableTableManager(_db, _db.liveProbeHistory);
  $$QualityScoresTableTableManager get qualityScores =>
      $$QualityScoresTableTableManager(_db, _db.qualityScores);
}
