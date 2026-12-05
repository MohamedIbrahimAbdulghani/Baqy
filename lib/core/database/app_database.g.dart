// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'app_database.dart';

// ignore_for_file: type=lint
class $CategoriesTable extends Categories
    with TableInfo<$CategoriesTable, CategoryData> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $CategoriesTable(this.attachedDatabase, [this._alias]);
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
  static const VerificationMeta _nameMeta = const VerificationMeta('name');
  @override
  late final GeneratedColumn<String> name = GeneratedColumn<String>(
    'name',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _iconMeta = const VerificationMeta('icon');
  @override
  late final GeneratedColumn<String> icon = GeneratedColumn<String>(
    'icon',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _colorHexMeta = const VerificationMeta(
    'colorHex',
  );
  @override
  late final GeneratedColumn<String> colorHex = GeneratedColumn<String>(
    'color',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _isDefaultMeta = const VerificationMeta(
    'isDefault',
  );
  @override
  late final GeneratedColumn<bool> isDefault = GeneratedColumn<bool>(
    'is_default',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("is_default" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _isArchivedMeta = const VerificationMeta(
    'isArchived',
  );
  @override
  late final GeneratedColumn<bool> isArchived = GeneratedColumn<bool>(
    'is_archived',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("is_archived" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _sortOrderMeta = const VerificationMeta(
    'sortOrder',
  );
  @override
  late final GeneratedColumn<int> sortOrder = GeneratedColumn<int>(
    'sort_order',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _createdByAiMeta = const VerificationMeta(
    'createdByAi',
  );
  @override
  late final GeneratedColumn<bool> createdByAi = GeneratedColumn<bool>(
    'created_by_ai',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("created_by_ai" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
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
    defaultValue: currentDateAndTime,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    name,
    icon,
    colorHex,
    isDefault,
    isArchived,
    sortOrder,
    createdByAi,
    createdAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'categories';
  @override
  VerificationContext validateIntegrity(
    Insertable<CategoryData> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('name')) {
      context.handle(
        _nameMeta,
        name.isAcceptableOrUnknown(data['name']!, _nameMeta),
      );
    } else if (isInserting) {
      context.missing(_nameMeta);
    }
    if (data.containsKey('icon')) {
      context.handle(
        _iconMeta,
        icon.isAcceptableOrUnknown(data['icon']!, _iconMeta),
      );
    } else if (isInserting) {
      context.missing(_iconMeta);
    }
    if (data.containsKey('color')) {
      context.handle(
        _colorHexMeta,
        colorHex.isAcceptableOrUnknown(data['color']!, _colorHexMeta),
      );
    } else if (isInserting) {
      context.missing(_colorHexMeta);
    }
    if (data.containsKey('is_default')) {
      context.handle(
        _isDefaultMeta,
        isDefault.isAcceptableOrUnknown(data['is_default']!, _isDefaultMeta),
      );
    }
    if (data.containsKey('is_archived')) {
      context.handle(
        _isArchivedMeta,
        isArchived.isAcceptableOrUnknown(data['is_archived']!, _isArchivedMeta),
      );
    }
    if (data.containsKey('sort_order')) {
      context.handle(
        _sortOrderMeta,
        sortOrder.isAcceptableOrUnknown(data['sort_order']!, _sortOrderMeta),
      );
    }
    if (data.containsKey('created_by_ai')) {
      context.handle(
        _createdByAiMeta,
        createdByAi.isAcceptableOrUnknown(
          data['created_by_ai']!,
          _createdByAiMeta,
        ),
      );
    }
    if (data.containsKey('created_at')) {
      context.handle(
        _createdAtMeta,
        createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  CategoryData map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return CategoryData(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      name: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}name'],
      )!,
      icon: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}icon'],
      )!,
      colorHex: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}color'],
      )!,
      isDefault: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}is_default'],
      )!,
      isArchived: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}is_archived'],
      )!,
      sortOrder: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}sort_order'],
      )!,
      createdByAi: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}created_by_ai'],
      )!,
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}created_at'],
      )!,
    );
  }

  @override
  $CategoriesTable createAlias(String alias) {
    return $CategoriesTable(attachedDatabase, alias);
  }
}

class CategoryData extends DataClass implements Insertable<CategoryData> {
  final int id;
  final String name;
  final String icon;
  final String colorHex;
  final bool isDefault;
  final bool isArchived;
  final int sortOrder;
  final bool createdByAi;
  final DateTime createdAt;
  const CategoryData({
    required this.id,
    required this.name,
    required this.icon,
    required this.colorHex,
    required this.isDefault,
    required this.isArchived,
    required this.sortOrder,
    required this.createdByAi,
    required this.createdAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['name'] = Variable<String>(name);
    map['icon'] = Variable<String>(icon);
    map['color'] = Variable<String>(colorHex);
    map['is_default'] = Variable<bool>(isDefault);
    map['is_archived'] = Variable<bool>(isArchived);
    map['sort_order'] = Variable<int>(sortOrder);
    map['created_by_ai'] = Variable<bool>(createdByAi);
    map['created_at'] = Variable<DateTime>(createdAt);
    return map;
  }

  CategoriesCompanion toCompanion(bool nullToAbsent) {
    return CategoriesCompanion(
      id: Value(id),
      name: Value(name),
      icon: Value(icon),
      colorHex: Value(colorHex),
      isDefault: Value(isDefault),
      isArchived: Value(isArchived),
      sortOrder: Value(sortOrder),
      createdByAi: Value(createdByAi),
      createdAt: Value(createdAt),
    );
  }

  factory CategoryData.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return CategoryData(
      id: serializer.fromJson<int>(json['id']),
      name: serializer.fromJson<String>(json['name']),
      icon: serializer.fromJson<String>(json['icon']),
      colorHex: serializer.fromJson<String>(json['colorHex']),
      isDefault: serializer.fromJson<bool>(json['isDefault']),
      isArchived: serializer.fromJson<bool>(json['isArchived']),
      sortOrder: serializer.fromJson<int>(json['sortOrder']),
      createdByAi: serializer.fromJson<bool>(json['createdByAi']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'name': serializer.toJson<String>(name),
      'icon': serializer.toJson<String>(icon),
      'colorHex': serializer.toJson<String>(colorHex),
      'isDefault': serializer.toJson<bool>(isDefault),
      'isArchived': serializer.toJson<bool>(isArchived),
      'sortOrder': serializer.toJson<int>(sortOrder),
      'createdByAi': serializer.toJson<bool>(createdByAi),
      'createdAt': serializer.toJson<DateTime>(createdAt),
    };
  }

  CategoryData copyWith({
    int? id,
    String? name,
    String? icon,
    String? colorHex,
    bool? isDefault,
    bool? isArchived,
    int? sortOrder,
    bool? createdByAi,
    DateTime? createdAt,
  }) => CategoryData(
    id: id ?? this.id,
    name: name ?? this.name,
    icon: icon ?? this.icon,
    colorHex: colorHex ?? this.colorHex,
    isDefault: isDefault ?? this.isDefault,
    isArchived: isArchived ?? this.isArchived,
    sortOrder: sortOrder ?? this.sortOrder,
    createdByAi: createdByAi ?? this.createdByAi,
    createdAt: createdAt ?? this.createdAt,
  );
  CategoryData copyWithCompanion(CategoriesCompanion data) {
    return CategoryData(
      id: data.id.present ? data.id.value : this.id,
      name: data.name.present ? data.name.value : this.name,
      icon: data.icon.present ? data.icon.value : this.icon,
      colorHex: data.colorHex.present ? data.colorHex.value : this.colorHex,
      isDefault: data.isDefault.present ? data.isDefault.value : this.isDefault,
      isArchived: data.isArchived.present
          ? data.isArchived.value
          : this.isArchived,
      sortOrder: data.sortOrder.present ? data.sortOrder.value : this.sortOrder,
      createdByAi: data.createdByAi.present
          ? data.createdByAi.value
          : this.createdByAi,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('CategoryData(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('icon: $icon, ')
          ..write('colorHex: $colorHex, ')
          ..write('isDefault: $isDefault, ')
          ..write('isArchived: $isArchived, ')
          ..write('sortOrder: $sortOrder, ')
          ..write('createdByAi: $createdByAi, ')
          ..write('createdAt: $createdAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    name,
    icon,
    colorHex,
    isDefault,
    isArchived,
    sortOrder,
    createdByAi,
    createdAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is CategoryData &&
          other.id == this.id &&
          other.name == this.name &&
          other.icon == this.icon &&
          other.colorHex == this.colorHex &&
          other.isDefault == this.isDefault &&
          other.isArchived == this.isArchived &&
          other.sortOrder == this.sortOrder &&
          other.createdByAi == this.createdByAi &&
          other.createdAt == this.createdAt);
}

class CategoriesCompanion extends UpdateCompanion<CategoryData> {
  final Value<int> id;
  final Value<String> name;
  final Value<String> icon;
  final Value<String> colorHex;
  final Value<bool> isDefault;
  final Value<bool> isArchived;
  final Value<int> sortOrder;
  final Value<bool> createdByAi;
  final Value<DateTime> createdAt;
  const CategoriesCompanion({
    this.id = const Value.absent(),
    this.name = const Value.absent(),
    this.icon = const Value.absent(),
    this.colorHex = const Value.absent(),
    this.isDefault = const Value.absent(),
    this.isArchived = const Value.absent(),
    this.sortOrder = const Value.absent(),
    this.createdByAi = const Value.absent(),
    this.createdAt = const Value.absent(),
  });
  CategoriesCompanion.insert({
    this.id = const Value.absent(),
    required String name,
    required String icon,
    required String colorHex,
    this.isDefault = const Value.absent(),
    this.isArchived = const Value.absent(),
    this.sortOrder = const Value.absent(),
    this.createdByAi = const Value.absent(),
    this.createdAt = const Value.absent(),
  }) : name = Value(name),
       icon = Value(icon),
       colorHex = Value(colorHex);
  static Insertable<CategoryData> custom({
    Expression<int>? id,
    Expression<String>? name,
    Expression<String>? icon,
    Expression<String>? colorHex,
    Expression<bool>? isDefault,
    Expression<bool>? isArchived,
    Expression<int>? sortOrder,
    Expression<bool>? createdByAi,
    Expression<DateTime>? createdAt,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (name != null) 'name': name,
      if (icon != null) 'icon': icon,
      if (colorHex != null) 'color': colorHex,
      if (isDefault != null) 'is_default': isDefault,
      if (isArchived != null) 'is_archived': isArchived,
      if (sortOrder != null) 'sort_order': sortOrder,
      if (createdByAi != null) 'created_by_ai': createdByAi,
      if (createdAt != null) 'created_at': createdAt,
    });
  }

  CategoriesCompanion copyWith({
    Value<int>? id,
    Value<String>? name,
    Value<String>? icon,
    Value<String>? colorHex,
    Value<bool>? isDefault,
    Value<bool>? isArchived,
    Value<int>? sortOrder,
    Value<bool>? createdByAi,
    Value<DateTime>? createdAt,
  }) {
    return CategoriesCompanion(
      id: id ?? this.id,
      name: name ?? this.name,
      icon: icon ?? this.icon,
      colorHex: colorHex ?? this.colorHex,
      isDefault: isDefault ?? this.isDefault,
      isArchived: isArchived ?? this.isArchived,
      sortOrder: sortOrder ?? this.sortOrder,
      createdByAi: createdByAi ?? this.createdByAi,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (name.present) {
      map['name'] = Variable<String>(name.value);
    }
    if (icon.present) {
      map['icon'] = Variable<String>(icon.value);
    }
    if (colorHex.present) {
      map['color'] = Variable<String>(colorHex.value);
    }
    if (isDefault.present) {
      map['is_default'] = Variable<bool>(isDefault.value);
    }
    if (isArchived.present) {
      map['is_archived'] = Variable<bool>(isArchived.value);
    }
    if (sortOrder.present) {
      map['sort_order'] = Variable<int>(sortOrder.value);
    }
    if (createdByAi.present) {
      map['created_by_ai'] = Variable<bool>(createdByAi.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<DateTime>(createdAt.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('CategoriesCompanion(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('icon: $icon, ')
          ..write('colorHex: $colorHex, ')
          ..write('isDefault: $isDefault, ')
          ..write('isArchived: $isArchived, ')
          ..write('sortOrder: $sortOrder, ')
          ..write('createdByAi: $createdByAi, ')
          ..write('createdAt: $createdAt')
          ..write(')'))
        .toString();
  }
}

class $TransactionsTable extends Transactions
    with TableInfo<$TransactionsTable, TransactionData> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $TransactionsTable(this.attachedDatabase, [this._alias]);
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
  static const VerificationMeta _amountMeta = const VerificationMeta('amount');
  @override
  late final GeneratedColumn<int> amount = GeneratedColumn<int>(
    'amount',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _descriptionMeta = const VerificationMeta(
    'description',
  );
  @override
  late final GeneratedColumn<String> description = GeneratedColumn<String>(
    'description',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _categoryIdMeta = const VerificationMeta(
    'categoryId',
  );
  @override
  late final GeneratedColumn<int> categoryId = GeneratedColumn<int>(
    'category_id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES categories (id)',
    ),
  );
  static const VerificationMeta _kindMeta = const VerificationMeta('kind');
  @override
  late final GeneratedColumn<String> kind = GeneratedColumn<String>(
    'kind',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _sourceMeta = const VerificationMeta('source');
  @override
  late final GeneratedColumn<String> source = GeneratedColumn<String>(
    'source',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _noteMeta = const VerificationMeta('note');
  @override
  late final GeneratedColumn<String> note = GeneratedColumn<String>(
    'note',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _foreignAmountMeta = const VerificationMeta(
    'foreignAmount',
  );
  @override
  late final GeneratedColumn<double> foreignAmount = GeneratedColumn<double>(
    'foreign_amount',
    aliasedName,
    true,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _foreignCurrencyMeta = const VerificationMeta(
    'foreignCurrency',
  );
  @override
  late final GeneratedColumn<String> foreignCurrency = GeneratedColumn<String>(
    'foreign_currency',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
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
    id,
    amount,
    description,
    categoryId,
    kind,
    source,
    note,
    foreignAmount,
    foreignCurrency,
    createdAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'transactions';
  @override
  VerificationContext validateIntegrity(
    Insertable<TransactionData> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('amount')) {
      context.handle(
        _amountMeta,
        amount.isAcceptableOrUnknown(data['amount']!, _amountMeta),
      );
    } else if (isInserting) {
      context.missing(_amountMeta);
    }
    if (data.containsKey('description')) {
      context.handle(
        _descriptionMeta,
        description.isAcceptableOrUnknown(
          data['description']!,
          _descriptionMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_descriptionMeta);
    }
    if (data.containsKey('category_id')) {
      context.handle(
        _categoryIdMeta,
        categoryId.isAcceptableOrUnknown(data['category_id']!, _categoryIdMeta),
      );
    } else if (isInserting) {
      context.missing(_categoryIdMeta);
    }
    if (data.containsKey('kind')) {
      context.handle(
        _kindMeta,
        kind.isAcceptableOrUnknown(data['kind']!, _kindMeta),
      );
    } else if (isInserting) {
      context.missing(_kindMeta);
    }
    if (data.containsKey('source')) {
      context.handle(
        _sourceMeta,
        source.isAcceptableOrUnknown(data['source']!, _sourceMeta),
      );
    } else if (isInserting) {
      context.missing(_sourceMeta);
    }
    if (data.containsKey('note')) {
      context.handle(
        _noteMeta,
        note.isAcceptableOrUnknown(data['note']!, _noteMeta),
      );
    }
    if (data.containsKey('foreign_amount')) {
      context.handle(
        _foreignAmountMeta,
        foreignAmount.isAcceptableOrUnknown(
          data['foreign_amount']!,
          _foreignAmountMeta,
        ),
      );
    }
    if (data.containsKey('foreign_currency')) {
      context.handle(
        _foreignCurrencyMeta,
        foreignCurrency.isAcceptableOrUnknown(
          data['foreign_currency']!,
          _foreignCurrencyMeta,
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
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  TransactionData map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return TransactionData(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      amount: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}amount'],
      )!,
      description: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}description'],
      )!,
      categoryId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}category_id'],
      )!,
      kind: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}kind'],
      )!,
      source: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}source'],
      )!,
      note: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}note'],
      ),
      foreignAmount: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}foreign_amount'],
      ),
      foreignCurrency: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}foreign_currency'],
      ),
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}created_at'],
      )!,
    );
  }

  @override
  $TransactionsTable createAlias(String alias) {
    return $TransactionsTable(attachedDatabase, alias);
  }
}

class TransactionData extends DataClass implements Insertable<TransactionData> {
  final int id;
  final int amount;
  final String description;
  final int categoryId;
  final String kind;
  final String source;
  final String? note;
  final double? foreignAmount;
  final String? foreignCurrency;
  final DateTime createdAt;
  const TransactionData({
    required this.id,
    required this.amount,
    required this.description,
    required this.categoryId,
    required this.kind,
    required this.source,
    this.note,
    this.foreignAmount,
    this.foreignCurrency,
    required this.createdAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['amount'] = Variable<int>(amount);
    map['description'] = Variable<String>(description);
    map['category_id'] = Variable<int>(categoryId);
    map['kind'] = Variable<String>(kind);
    map['source'] = Variable<String>(source);
    if (!nullToAbsent || note != null) {
      map['note'] = Variable<String>(note);
    }
    if (!nullToAbsent || foreignAmount != null) {
      map['foreign_amount'] = Variable<double>(foreignAmount);
    }
    if (!nullToAbsent || foreignCurrency != null) {
      map['foreign_currency'] = Variable<String>(foreignCurrency);
    }
    map['created_at'] = Variable<DateTime>(createdAt);
    return map;
  }

  TransactionsCompanion toCompanion(bool nullToAbsent) {
    return TransactionsCompanion(
      id: Value(id),
      amount: Value(amount),
      description: Value(description),
      categoryId: Value(categoryId),
      kind: Value(kind),
      source: Value(source),
      note: note == null && nullToAbsent ? const Value.absent() : Value(note),
      foreignAmount: foreignAmount == null && nullToAbsent
          ? const Value.absent()
          : Value(foreignAmount),
      foreignCurrency: foreignCurrency == null && nullToAbsent
          ? const Value.absent()
          : Value(foreignCurrency),
      createdAt: Value(createdAt),
    );
  }

  factory TransactionData.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return TransactionData(
      id: serializer.fromJson<int>(json['id']),
      amount: serializer.fromJson<int>(json['amount']),
      description: serializer.fromJson<String>(json['description']),
      categoryId: serializer.fromJson<int>(json['categoryId']),
      kind: serializer.fromJson<String>(json['kind']),
      source: serializer.fromJson<String>(json['source']),
      note: serializer.fromJson<String?>(json['note']),
      foreignAmount: serializer.fromJson<double?>(json['foreignAmount']),
      foreignCurrency: serializer.fromJson<String?>(json['foreignCurrency']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'amount': serializer.toJson<int>(amount),
      'description': serializer.toJson<String>(description),
      'categoryId': serializer.toJson<int>(categoryId),
      'kind': serializer.toJson<String>(kind),
      'source': serializer.toJson<String>(source),
      'note': serializer.toJson<String?>(note),
      'foreignAmount': serializer.toJson<double?>(foreignAmount),
      'foreignCurrency': serializer.toJson<String?>(foreignCurrency),
      'createdAt': serializer.toJson<DateTime>(createdAt),
    };
  }

  TransactionData copyWith({
    int? id,
    int? amount,
    String? description,
    int? categoryId,
    String? kind,
    String? source,
    Value<String?> note = const Value.absent(),
    Value<double?> foreignAmount = const Value.absent(),
    Value<String?> foreignCurrency = const Value.absent(),
    DateTime? createdAt,
  }) => TransactionData(
    id: id ?? this.id,
    amount: amount ?? this.amount,
    description: description ?? this.description,
    categoryId: categoryId ?? this.categoryId,
    kind: kind ?? this.kind,
    source: source ?? this.source,
    note: note.present ? note.value : this.note,
    foreignAmount: foreignAmount.present
        ? foreignAmount.value
        : this.foreignAmount,
    foreignCurrency: foreignCurrency.present
        ? foreignCurrency.value
        : this.foreignCurrency,
    createdAt: createdAt ?? this.createdAt,
  );
  TransactionData copyWithCompanion(TransactionsCompanion data) {
    return TransactionData(
      id: data.id.present ? data.id.value : this.id,
      amount: data.amount.present ? data.amount.value : this.amount,
      description: data.description.present
          ? data.description.value
          : this.description,
      categoryId: data.categoryId.present
          ? data.categoryId.value
          : this.categoryId,
      kind: data.kind.present ? data.kind.value : this.kind,
      source: data.source.present ? data.source.value : this.source,
      note: data.note.present ? data.note.value : this.note,
      foreignAmount: data.foreignAmount.present
          ? data.foreignAmount.value
          : this.foreignAmount,
      foreignCurrency: data.foreignCurrency.present
          ? data.foreignCurrency.value
          : this.foreignCurrency,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('TransactionData(')
          ..write('id: $id, ')
          ..write('amount: $amount, ')
          ..write('description: $description, ')
          ..write('categoryId: $categoryId, ')
          ..write('kind: $kind, ')
          ..write('source: $source, ')
          ..write('note: $note, ')
          ..write('foreignAmount: $foreignAmount, ')
          ..write('foreignCurrency: $foreignCurrency, ')
          ..write('createdAt: $createdAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    amount,
    description,
    categoryId,
    kind,
    source,
    note,
    foreignAmount,
    foreignCurrency,
    createdAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is TransactionData &&
          other.id == this.id &&
          other.amount == this.amount &&
          other.description == this.description &&
          other.categoryId == this.categoryId &&
          other.kind == this.kind &&
          other.source == this.source &&
          other.note == this.note &&
          other.foreignAmount == this.foreignAmount &&
          other.foreignCurrency == this.foreignCurrency &&
          other.createdAt == this.createdAt);
}

class TransactionsCompanion extends UpdateCompanion<TransactionData> {
  final Value<int> id;
  final Value<int> amount;
  final Value<String> description;
  final Value<int> categoryId;
  final Value<String> kind;
  final Value<String> source;
  final Value<String?> note;
  final Value<double?> foreignAmount;
  final Value<String?> foreignCurrency;
  final Value<DateTime> createdAt;
  const TransactionsCompanion({
    this.id = const Value.absent(),
    this.amount = const Value.absent(),
    this.description = const Value.absent(),
    this.categoryId = const Value.absent(),
    this.kind = const Value.absent(),
    this.source = const Value.absent(),
    this.note = const Value.absent(),
    this.foreignAmount = const Value.absent(),
    this.foreignCurrency = const Value.absent(),
    this.createdAt = const Value.absent(),
  });
  TransactionsCompanion.insert({
    this.id = const Value.absent(),
    required int amount,
    required String description,
    required int categoryId,
    required String kind,
    required String source,
    this.note = const Value.absent(),
    this.foreignAmount = const Value.absent(),
    this.foreignCurrency = const Value.absent(),
    required DateTime createdAt,
  }) : amount = Value(amount),
       description = Value(description),
       categoryId = Value(categoryId),
       kind = Value(kind),
       source = Value(source),
       createdAt = Value(createdAt);
  static Insertable<TransactionData> custom({
    Expression<int>? id,
    Expression<int>? amount,
    Expression<String>? description,
    Expression<int>? categoryId,
    Expression<String>? kind,
    Expression<String>? source,
    Expression<String>? note,
    Expression<double>? foreignAmount,
    Expression<String>? foreignCurrency,
    Expression<DateTime>? createdAt,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (amount != null) 'amount': amount,
      if (description != null) 'description': description,
      if (categoryId != null) 'category_id': categoryId,
      if (kind != null) 'kind': kind,
      if (source != null) 'source': source,
      if (note != null) 'note': note,
      if (foreignAmount != null) 'foreign_amount': foreignAmount,
      if (foreignCurrency != null) 'foreign_currency': foreignCurrency,
      if (createdAt != null) 'created_at': createdAt,
    });
  }

  TransactionsCompanion copyWith({
    Value<int>? id,
    Value<int>? amount,
    Value<String>? description,
    Value<int>? categoryId,
    Value<String>? kind,
    Value<String>? source,
    Value<String?>? note,
    Value<double?>? foreignAmount,
    Value<String?>? foreignCurrency,
    Value<DateTime>? createdAt,
  }) {
    return TransactionsCompanion(
      id: id ?? this.id,
      amount: amount ?? this.amount,
      description: description ?? this.description,
      categoryId: categoryId ?? this.categoryId,
      kind: kind ?? this.kind,
      source: source ?? this.source,
      note: note ?? this.note,
      foreignAmount: foreignAmount ?? this.foreignAmount,
      foreignCurrency: foreignCurrency ?? this.foreignCurrency,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (amount.present) {
      map['amount'] = Variable<int>(amount.value);
    }
    if (description.present) {
      map['description'] = Variable<String>(description.value);
    }
    if (categoryId.present) {
      map['category_id'] = Variable<int>(categoryId.value);
    }
    if (kind.present) {
      map['kind'] = Variable<String>(kind.value);
    }
    if (source.present) {
      map['source'] = Variable<String>(source.value);
    }
    if (note.present) {
      map['note'] = Variable<String>(note.value);
    }
    if (foreignAmount.present) {
      map['foreign_amount'] = Variable<double>(foreignAmount.value);
    }
    if (foreignCurrency.present) {
      map['foreign_currency'] = Variable<String>(foreignCurrency.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<DateTime>(createdAt.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('TransactionsCompanion(')
          ..write('id: $id, ')
          ..write('amount: $amount, ')
          ..write('description: $description, ')
          ..write('categoryId: $categoryId, ')
          ..write('kind: $kind, ')
          ..write('source: $source, ')
          ..write('note: $note, ')
          ..write('foreignAmount: $foreignAmount, ')
          ..write('foreignCurrency: $foreignCurrency, ')
          ..write('createdAt: $createdAt')
          ..write(')'))
        .toString();
  }
}

class $UserRulesTable extends UserRules
    with TableInfo<$UserRulesTable, UserRuleData> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $UserRulesTable(this.attachedDatabase, [this._alias]);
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
  static const VerificationMeta _keywordMeta = const VerificationMeta(
    'keyword',
  );
  @override
  late final GeneratedColumn<String> keyword = GeneratedColumn<String>(
    'keyword',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _categoryIdMeta = const VerificationMeta(
    'categoryId',
  );
  @override
  late final GeneratedColumn<int> categoryId = GeneratedColumn<int>(
    'category_id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES categories (id)',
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
    defaultValue: currentDateAndTime,
  );
  @override
  List<GeneratedColumn> get $columns => [id, keyword, categoryId, createdAt];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'user_rules';
  @override
  VerificationContext validateIntegrity(
    Insertable<UserRuleData> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('keyword')) {
      context.handle(
        _keywordMeta,
        keyword.isAcceptableOrUnknown(data['keyword']!, _keywordMeta),
      );
    } else if (isInserting) {
      context.missing(_keywordMeta);
    }
    if (data.containsKey('category_id')) {
      context.handle(
        _categoryIdMeta,
        categoryId.isAcceptableOrUnknown(data['category_id']!, _categoryIdMeta),
      );
    } else if (isInserting) {
      context.missing(_categoryIdMeta);
    }
    if (data.containsKey('created_at')) {
      context.handle(
        _createdAtMeta,
        createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  UserRuleData map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return UserRuleData(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      keyword: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}keyword'],
      )!,
      categoryId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}category_id'],
      )!,
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}created_at'],
      )!,
    );
  }

  @override
  $UserRulesTable createAlias(String alias) {
    return $UserRulesTable(attachedDatabase, alias);
  }
}

class UserRuleData extends DataClass implements Insertable<UserRuleData> {
  final int id;
  final String keyword;
  final int categoryId;
  final DateTime createdAt;
  const UserRuleData({
    required this.id,
    required this.keyword,
    required this.categoryId,
    required this.createdAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['keyword'] = Variable<String>(keyword);
    map['category_id'] = Variable<int>(categoryId);
    map['created_at'] = Variable<DateTime>(createdAt);
    return map;
  }

  UserRulesCompanion toCompanion(bool nullToAbsent) {
    return UserRulesCompanion(
      id: Value(id),
      keyword: Value(keyword),
      categoryId: Value(categoryId),
      createdAt: Value(createdAt),
    );
  }

  factory UserRuleData.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return UserRuleData(
      id: serializer.fromJson<int>(json['id']),
      keyword: serializer.fromJson<String>(json['keyword']),
      categoryId: serializer.fromJson<int>(json['categoryId']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'keyword': serializer.toJson<String>(keyword),
      'categoryId': serializer.toJson<int>(categoryId),
      'createdAt': serializer.toJson<DateTime>(createdAt),
    };
  }

  UserRuleData copyWith({
    int? id,
    String? keyword,
    int? categoryId,
    DateTime? createdAt,
  }) => UserRuleData(
    id: id ?? this.id,
    keyword: keyword ?? this.keyword,
    categoryId: categoryId ?? this.categoryId,
    createdAt: createdAt ?? this.createdAt,
  );
  UserRuleData copyWithCompanion(UserRulesCompanion data) {
    return UserRuleData(
      id: data.id.present ? data.id.value : this.id,
      keyword: data.keyword.present ? data.keyword.value : this.keyword,
      categoryId: data.categoryId.present
          ? data.categoryId.value
          : this.categoryId,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('UserRuleData(')
          ..write('id: $id, ')
          ..write('keyword: $keyword, ')
          ..write('categoryId: $categoryId, ')
          ..write('createdAt: $createdAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, keyword, categoryId, createdAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is UserRuleData &&
          other.id == this.id &&
          other.keyword == this.keyword &&
          other.categoryId == this.categoryId &&
          other.createdAt == this.createdAt);
}

class UserRulesCompanion extends UpdateCompanion<UserRuleData> {
  final Value<int> id;
  final Value<String> keyword;
  final Value<int> categoryId;
  final Value<DateTime> createdAt;
  const UserRulesCompanion({
    this.id = const Value.absent(),
    this.keyword = const Value.absent(),
    this.categoryId = const Value.absent(),
    this.createdAt = const Value.absent(),
  });
  UserRulesCompanion.insert({
    this.id = const Value.absent(),
    required String keyword,
    required int categoryId,
    this.createdAt = const Value.absent(),
  }) : keyword = Value(keyword),
       categoryId = Value(categoryId);
  static Insertable<UserRuleData> custom({
    Expression<int>? id,
    Expression<String>? keyword,
    Expression<int>? categoryId,
    Expression<DateTime>? createdAt,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (keyword != null) 'keyword': keyword,
      if (categoryId != null) 'category_id': categoryId,
      if (createdAt != null) 'created_at': createdAt,
    });
  }

  UserRulesCompanion copyWith({
    Value<int>? id,
    Value<String>? keyword,
    Value<int>? categoryId,
    Value<DateTime>? createdAt,
  }) {
    return UserRulesCompanion(
      id: id ?? this.id,
      keyword: keyword ?? this.keyword,
      categoryId: categoryId ?? this.categoryId,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (keyword.present) {
      map['keyword'] = Variable<String>(keyword.value);
    }
    if (categoryId.present) {
      map['category_id'] = Variable<int>(categoryId.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<DateTime>(createdAt.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('UserRulesCompanion(')
          ..write('id: $id, ')
          ..write('keyword: $keyword, ')
          ..write('categoryId: $categoryId, ')
          ..write('createdAt: $createdAt')
          ..write(')'))
        .toString();
  }
}

class $MonthBudgetsTable extends MonthBudgets
    with TableInfo<$MonthBudgetsTable, MonthBudgetData> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $MonthBudgetsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _yearMonthMeta = const VerificationMeta(
    'yearMonth',
  );
  @override
  late final GeneratedColumn<String> yearMonth = GeneratedColumn<String>(
    'year_month',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _amountMeta = const VerificationMeta('amount');
  @override
  late final GeneratedColumn<int> amount = GeneratedColumn<int>(
    'amount',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [yearMonth, amount];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'month_budgets';
  @override
  VerificationContext validateIntegrity(
    Insertable<MonthBudgetData> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('year_month')) {
      context.handle(
        _yearMonthMeta,
        yearMonth.isAcceptableOrUnknown(data['year_month']!, _yearMonthMeta),
      );
    } else if (isInserting) {
      context.missing(_yearMonthMeta);
    }
    if (data.containsKey('amount')) {
      context.handle(
        _amountMeta,
        amount.isAcceptableOrUnknown(data['amount']!, _amountMeta),
      );
    } else if (isInserting) {
      context.missing(_amountMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {yearMonth};
  @override
  MonthBudgetData map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return MonthBudgetData(
      yearMonth: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}year_month'],
      )!,
      amount: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}amount'],
      )!,
    );
  }

  @override
  $MonthBudgetsTable createAlias(String alias) {
    return $MonthBudgetsTable(attachedDatabase, alias);
  }
}

class MonthBudgetData extends DataClass implements Insertable<MonthBudgetData> {
  final String yearMonth;
  final int amount;
  const MonthBudgetData({required this.yearMonth, required this.amount});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['year_month'] = Variable<String>(yearMonth);
    map['amount'] = Variable<int>(amount);
    return map;
  }

  MonthBudgetsCompanion toCompanion(bool nullToAbsent) {
    return MonthBudgetsCompanion(
      yearMonth: Value(yearMonth),
      amount: Value(amount),
    );
  }

  factory MonthBudgetData.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return MonthBudgetData(
      yearMonth: serializer.fromJson<String>(json['yearMonth']),
      amount: serializer.fromJson<int>(json['amount']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'yearMonth': serializer.toJson<String>(yearMonth),
      'amount': serializer.toJson<int>(amount),
    };
  }

  MonthBudgetData copyWith({String? yearMonth, int? amount}) => MonthBudgetData(
    yearMonth: yearMonth ?? this.yearMonth,
    amount: amount ?? this.amount,
  );
  MonthBudgetData copyWithCompanion(MonthBudgetsCompanion data) {
    return MonthBudgetData(
      yearMonth: data.yearMonth.present ? data.yearMonth.value : this.yearMonth,
      amount: data.amount.present ? data.amount.value : this.amount,
    );
  }

  @override
  String toString() {
    return (StringBuffer('MonthBudgetData(')
          ..write('yearMonth: $yearMonth, ')
          ..write('amount: $amount')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(yearMonth, amount);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is MonthBudgetData &&
          other.yearMonth == this.yearMonth &&
          other.amount == this.amount);
}

class MonthBudgetsCompanion extends UpdateCompanion<MonthBudgetData> {
  final Value<String> yearMonth;
  final Value<int> amount;
  final Value<int> rowid;
  const MonthBudgetsCompanion({
    this.yearMonth = const Value.absent(),
    this.amount = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  MonthBudgetsCompanion.insert({
    required String yearMonth,
    required int amount,
    this.rowid = const Value.absent(),
  }) : yearMonth = Value(yearMonth),
       amount = Value(amount);
  static Insertable<MonthBudgetData> custom({
    Expression<String>? yearMonth,
    Expression<int>? amount,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (yearMonth != null) 'year_month': yearMonth,
      if (amount != null) 'amount': amount,
      if (rowid != null) 'rowid': rowid,
    });
  }

  MonthBudgetsCompanion copyWith({
    Value<String>? yearMonth,
    Value<int>? amount,
    Value<int>? rowid,
  }) {
    return MonthBudgetsCompanion(
      yearMonth: yearMonth ?? this.yearMonth,
      amount: amount ?? this.amount,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (yearMonth.present) {
      map['year_month'] = Variable<String>(yearMonth.value);
    }
    if (amount.present) {
      map['amount'] = Variable<int>(amount.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('MonthBudgetsCompanion(')
          ..write('yearMonth: $yearMonth, ')
          ..write('amount: $amount, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $GoalsTable extends Goals with TableInfo<$GoalsTable, GoalData> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $GoalsTable(this.attachedDatabase, [this._alias]);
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
  static const VerificationMeta _nameMeta = const VerificationMeta('name');
  @override
  late final GeneratedColumn<String> name = GeneratedColumn<String>(
    'name',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _targetAmountMeta = const VerificationMeta(
    'targetAmount',
  );
  @override
  late final GeneratedColumn<int> targetAmount = GeneratedColumn<int>(
    'target_amount',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _monthlySavingMeta = const VerificationMeta(
    'monthlySaving',
  );
  @override
  late final GeneratedColumn<int> monthlySaving = GeneratedColumn<int>(
    'monthly_saving',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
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
  static const VerificationMeta _iconMeta = const VerificationMeta('icon');
  @override
  late final GeneratedColumn<String> icon = GeneratedColumn<String>(
    'icon',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    name,
    targetAmount,
    monthlySaving,
    createdAt,
    icon,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'goals';
  @override
  VerificationContext validateIntegrity(
    Insertable<GoalData> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('name')) {
      context.handle(
        _nameMeta,
        name.isAcceptableOrUnknown(data['name']!, _nameMeta),
      );
    } else if (isInserting) {
      context.missing(_nameMeta);
    }
    if (data.containsKey('target_amount')) {
      context.handle(
        _targetAmountMeta,
        targetAmount.isAcceptableOrUnknown(
          data['target_amount']!,
          _targetAmountMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_targetAmountMeta);
    }
    if (data.containsKey('monthly_saving')) {
      context.handle(
        _monthlySavingMeta,
        monthlySaving.isAcceptableOrUnknown(
          data['monthly_saving']!,
          _monthlySavingMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_monthlySavingMeta);
    }
    if (data.containsKey('created_at')) {
      context.handle(
        _createdAtMeta,
        createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta),
      );
    } else if (isInserting) {
      context.missing(_createdAtMeta);
    }
    if (data.containsKey('icon')) {
      context.handle(
        _iconMeta,
        icon.isAcceptableOrUnknown(data['icon']!, _iconMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  GoalData map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return GoalData(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      name: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}name'],
      )!,
      targetAmount: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}target_amount'],
      )!,
      monthlySaving: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}monthly_saving'],
      )!,
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}created_at'],
      )!,
      icon: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}icon'],
      ),
    );
  }

  @override
  $GoalsTable createAlias(String alias) {
    return $GoalsTable(attachedDatabase, alias);
  }
}

class GoalData extends DataClass implements Insertable<GoalData> {
  final int id;
  final String name;
  final int targetAmount;
  final int monthlySaving;
  final DateTime createdAt;
  final String? icon;
  const GoalData({
    required this.id,
    required this.name,
    required this.targetAmount,
    required this.monthlySaving,
    required this.createdAt,
    this.icon,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['name'] = Variable<String>(name);
    map['target_amount'] = Variable<int>(targetAmount);
    map['monthly_saving'] = Variable<int>(monthlySaving);
    map['created_at'] = Variable<DateTime>(createdAt);
    if (!nullToAbsent || icon != null) {
      map['icon'] = Variable<String>(icon);
    }
    return map;
  }

  GoalsCompanion toCompanion(bool nullToAbsent) {
    return GoalsCompanion(
      id: Value(id),
      name: Value(name),
      targetAmount: Value(targetAmount),
      monthlySaving: Value(monthlySaving),
      createdAt: Value(createdAt),
      icon: icon == null && nullToAbsent ? const Value.absent() : Value(icon),
    );
  }

  factory GoalData.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return GoalData(
      id: serializer.fromJson<int>(json['id']),
      name: serializer.fromJson<String>(json['name']),
      targetAmount: serializer.fromJson<int>(json['targetAmount']),
      monthlySaving: serializer.fromJson<int>(json['monthlySaving']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
      icon: serializer.fromJson<String?>(json['icon']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'name': serializer.toJson<String>(name),
      'targetAmount': serializer.toJson<int>(targetAmount),
      'monthlySaving': serializer.toJson<int>(monthlySaving),
      'createdAt': serializer.toJson<DateTime>(createdAt),
      'icon': serializer.toJson<String?>(icon),
    };
  }

  GoalData copyWith({
    int? id,
    String? name,
    int? targetAmount,
    int? monthlySaving,
    DateTime? createdAt,
    Value<String?> icon = const Value.absent(),
  }) => GoalData(
    id: id ?? this.id,
    name: name ?? this.name,
    targetAmount: targetAmount ?? this.targetAmount,
    monthlySaving: monthlySaving ?? this.monthlySaving,
    createdAt: createdAt ?? this.createdAt,
    icon: icon.present ? icon.value : this.icon,
  );
  GoalData copyWithCompanion(GoalsCompanion data) {
    return GoalData(
      id: data.id.present ? data.id.value : this.id,
      name: data.name.present ? data.name.value : this.name,
      targetAmount: data.targetAmount.present
          ? data.targetAmount.value
          : this.targetAmount,
      monthlySaving: data.monthlySaving.present
          ? data.monthlySaving.value
          : this.monthlySaving,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      icon: data.icon.present ? data.icon.value : this.icon,
    );
  }

  @override
  String toString() {
    return (StringBuffer('GoalData(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('targetAmount: $targetAmount, ')
          ..write('monthlySaving: $monthlySaving, ')
          ..write('createdAt: $createdAt, ')
          ..write('icon: $icon')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode =>
      Object.hash(id, name, targetAmount, monthlySaving, createdAt, icon);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is GoalData &&
          other.id == this.id &&
          other.name == this.name &&
          other.targetAmount == this.targetAmount &&
          other.monthlySaving == this.monthlySaving &&
          other.createdAt == this.createdAt &&
          other.icon == this.icon);
}

class GoalsCompanion extends UpdateCompanion<GoalData> {
  final Value<int> id;
  final Value<String> name;
  final Value<int> targetAmount;
  final Value<int> monthlySaving;
  final Value<DateTime> createdAt;
  final Value<String?> icon;
  const GoalsCompanion({
    this.id = const Value.absent(),
    this.name = const Value.absent(),
    this.targetAmount = const Value.absent(),
    this.monthlySaving = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.icon = const Value.absent(),
  });
  GoalsCompanion.insert({
    this.id = const Value.absent(),
    required String name,
    required int targetAmount,
    required int monthlySaving,
    required DateTime createdAt,
    this.icon = const Value.absent(),
  }) : name = Value(name),
       targetAmount = Value(targetAmount),
       monthlySaving = Value(monthlySaving),
       createdAt = Value(createdAt);
  static Insertable<GoalData> custom({
    Expression<int>? id,
    Expression<String>? name,
    Expression<int>? targetAmount,
    Expression<int>? monthlySaving,
    Expression<DateTime>? createdAt,
    Expression<String>? icon,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (name != null) 'name': name,
      if (targetAmount != null) 'target_amount': targetAmount,
      if (monthlySaving != null) 'monthly_saving': monthlySaving,
      if (createdAt != null) 'created_at': createdAt,
      if (icon != null) 'icon': icon,
    });
  }

  GoalsCompanion copyWith({
    Value<int>? id,
    Value<String>? name,
    Value<int>? targetAmount,
    Value<int>? monthlySaving,
    Value<DateTime>? createdAt,
    Value<String?>? icon,
  }) {
    return GoalsCompanion(
      id: id ?? this.id,
      name: name ?? this.name,
      targetAmount: targetAmount ?? this.targetAmount,
      monthlySaving: monthlySaving ?? this.monthlySaving,
      createdAt: createdAt ?? this.createdAt,
      icon: icon ?? this.icon,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (name.present) {
      map['name'] = Variable<String>(name.value);
    }
    if (targetAmount.present) {
      map['target_amount'] = Variable<int>(targetAmount.value);
    }
    if (monthlySaving.present) {
      map['monthly_saving'] = Variable<int>(monthlySaving.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<DateTime>(createdAt.value);
    }
    if (icon.present) {
      map['icon'] = Variable<String>(icon.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('GoalsCompanion(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('targetAmount: $targetAmount, ')
          ..write('monthlySaving: $monthlySaving, ')
          ..write('createdAt: $createdAt, ')
          ..write('icon: $icon')
          ..write(')'))
        .toString();
  }
}

class $GoalSavingsTable extends GoalSavings
    with TableInfo<$GoalSavingsTable, GoalSavingData> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $GoalSavingsTable(this.attachedDatabase, [this._alias]);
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
  static const VerificationMeta _goalIdMeta = const VerificationMeta('goalId');
  @override
  late final GeneratedColumn<int> goalId = GeneratedColumn<int>(
    'goal_id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES goals (id)',
    ),
  );
  static const VerificationMeta _amountMeta = const VerificationMeta('amount');
  @override
  late final GeneratedColumn<int> amount = GeneratedColumn<int>(
    'amount',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _savedAtMeta = const VerificationMeta(
    'savedAt',
  );
  @override
  late final GeneratedColumn<DateTime> savedAt = GeneratedColumn<DateTime>(
    'saved_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [id, goalId, amount, savedAt];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'goal_savings';
  @override
  VerificationContext validateIntegrity(
    Insertable<GoalSavingData> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('goal_id')) {
      context.handle(
        _goalIdMeta,
        goalId.isAcceptableOrUnknown(data['goal_id']!, _goalIdMeta),
      );
    } else if (isInserting) {
      context.missing(_goalIdMeta);
    }
    if (data.containsKey('amount')) {
      context.handle(
        _amountMeta,
        amount.isAcceptableOrUnknown(data['amount']!, _amountMeta),
      );
    } else if (isInserting) {
      context.missing(_amountMeta);
    }
    if (data.containsKey('saved_at')) {
      context.handle(
        _savedAtMeta,
        savedAt.isAcceptableOrUnknown(data['saved_at']!, _savedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_savedAtMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  GoalSavingData map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return GoalSavingData(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      goalId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}goal_id'],
      )!,
      amount: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}amount'],
      )!,
      savedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}saved_at'],
      )!,
    );
  }

  @override
  $GoalSavingsTable createAlias(String alias) {
    return $GoalSavingsTable(attachedDatabase, alias);
  }
}

class GoalSavingData extends DataClass implements Insertable<GoalSavingData> {
  final int id;
  final int goalId;
  final int amount;
  final DateTime savedAt;
  const GoalSavingData({
    required this.id,
    required this.goalId,
    required this.amount,
    required this.savedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['goal_id'] = Variable<int>(goalId);
    map['amount'] = Variable<int>(amount);
    map['saved_at'] = Variable<DateTime>(savedAt);
    return map;
  }

  GoalSavingsCompanion toCompanion(bool nullToAbsent) {
    return GoalSavingsCompanion(
      id: Value(id),
      goalId: Value(goalId),
      amount: Value(amount),
      savedAt: Value(savedAt),
    );
  }

  factory GoalSavingData.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return GoalSavingData(
      id: serializer.fromJson<int>(json['id']),
      goalId: serializer.fromJson<int>(json['goalId']),
      amount: serializer.fromJson<int>(json['amount']),
      savedAt: serializer.fromJson<DateTime>(json['savedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'goalId': serializer.toJson<int>(goalId),
      'amount': serializer.toJson<int>(amount),
      'savedAt': serializer.toJson<DateTime>(savedAt),
    };
  }

  GoalSavingData copyWith({
    int? id,
    int? goalId,
    int? amount,
    DateTime? savedAt,
  }) => GoalSavingData(
    id: id ?? this.id,
    goalId: goalId ?? this.goalId,
    amount: amount ?? this.amount,
    savedAt: savedAt ?? this.savedAt,
  );
  GoalSavingData copyWithCompanion(GoalSavingsCompanion data) {
    return GoalSavingData(
      id: data.id.present ? data.id.value : this.id,
      goalId: data.goalId.present ? data.goalId.value : this.goalId,
      amount: data.amount.present ? data.amount.value : this.amount,
      savedAt: data.savedAt.present ? data.savedAt.value : this.savedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('GoalSavingData(')
          ..write('id: $id, ')
          ..write('goalId: $goalId, ')
          ..write('amount: $amount, ')
          ..write('savedAt: $savedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, goalId, amount, savedAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is GoalSavingData &&
          other.id == this.id &&
          other.goalId == this.goalId &&
          other.amount == this.amount &&
          other.savedAt == this.savedAt);
}

class GoalSavingsCompanion extends UpdateCompanion<GoalSavingData> {
  final Value<int> id;
  final Value<int> goalId;
  final Value<int> amount;
  final Value<DateTime> savedAt;
  const GoalSavingsCompanion({
    this.id = const Value.absent(),
    this.goalId = const Value.absent(),
    this.amount = const Value.absent(),
    this.savedAt = const Value.absent(),
  });
  GoalSavingsCompanion.insert({
    this.id = const Value.absent(),
    required int goalId,
    required int amount,
    required DateTime savedAt,
  }) : goalId = Value(goalId),
       amount = Value(amount),
       savedAt = Value(savedAt);
  static Insertable<GoalSavingData> custom({
    Expression<int>? id,
    Expression<int>? goalId,
    Expression<int>? amount,
    Expression<DateTime>? savedAt,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (goalId != null) 'goal_id': goalId,
      if (amount != null) 'amount': amount,
      if (savedAt != null) 'saved_at': savedAt,
    });
  }

  GoalSavingsCompanion copyWith({
    Value<int>? id,
    Value<int>? goalId,
    Value<int>? amount,
    Value<DateTime>? savedAt,
  }) {
    return GoalSavingsCompanion(
      id: id ?? this.id,
      goalId: goalId ?? this.goalId,
      amount: amount ?? this.amount,
      savedAt: savedAt ?? this.savedAt,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (goalId.present) {
      map['goal_id'] = Variable<int>(goalId.value);
    }
    if (amount.present) {
      map['amount'] = Variable<int>(amount.value);
    }
    if (savedAt.present) {
      map['saved_at'] = Variable<DateTime>(savedAt.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('GoalSavingsCompanion(')
          ..write('id: $id, ')
          ..write('goalId: $goalId, ')
          ..write('amount: $amount, ')
          ..write('savedAt: $savedAt')
          ..write(')'))
        .toString();
  }
}

class $RemindersTable extends Reminders
    with TableInfo<$RemindersTable, ReminderData> {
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
  static const VerificationMeta _nameMeta = const VerificationMeta('name');
  @override
  late final GeneratedColumn<String> name = GeneratedColumn<String>(
    'name',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _amountMeta = const VerificationMeta('amount');
  @override
  late final GeneratedColumn<int> amount = GeneratedColumn<int>(
    'amount',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _dueDateMeta = const VerificationMeta(
    'dueDate',
  );
  @override
  late final GeneratedColumn<DateTime> dueDate = GeneratedColumn<DateTime>(
    'due_date',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _repeatMeta = const VerificationMeta('repeat');
  @override
  late final GeneratedColumn<String> repeat = GeneratedColumn<String>(
    'repeat',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _leadDaysMeta = const VerificationMeta(
    'leadDays',
  );
  @override
  late final GeneratedColumn<int> leadDays = GeneratedColumn<int>(
    'lead_days',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    name,
    amount,
    dueDate,
    repeat,
    leadDays,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'reminders';
  @override
  VerificationContext validateIntegrity(
    Insertable<ReminderData> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('name')) {
      context.handle(
        _nameMeta,
        name.isAcceptableOrUnknown(data['name']!, _nameMeta),
      );
    } else if (isInserting) {
      context.missing(_nameMeta);
    }
    if (data.containsKey('amount')) {
      context.handle(
        _amountMeta,
        amount.isAcceptableOrUnknown(data['amount']!, _amountMeta),
      );
    } else if (isInserting) {
      context.missing(_amountMeta);
    }
    if (data.containsKey('due_date')) {
      context.handle(
        _dueDateMeta,
        dueDate.isAcceptableOrUnknown(data['due_date']!, _dueDateMeta),
      );
    } else if (isInserting) {
      context.missing(_dueDateMeta);
    }
    if (data.containsKey('repeat')) {
      context.handle(
        _repeatMeta,
        repeat.isAcceptableOrUnknown(data['repeat']!, _repeatMeta),
      );
    } else if (isInserting) {
      context.missing(_repeatMeta);
    }
    if (data.containsKey('lead_days')) {
      context.handle(
        _leadDaysMeta,
        leadDays.isAcceptableOrUnknown(data['lead_days']!, _leadDaysMeta),
      );
    } else if (isInserting) {
      context.missing(_leadDaysMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  ReminderData map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return ReminderData(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      name: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}name'],
      )!,
      amount: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}amount'],
      )!,
      dueDate: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}due_date'],
      )!,
      repeat: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}repeat'],
      )!,
      leadDays: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}lead_days'],
      )!,
    );
  }

  @override
  $RemindersTable createAlias(String alias) {
    return $RemindersTable(attachedDatabase, alias);
  }
}

class ReminderData extends DataClass implements Insertable<ReminderData> {
  final int id;
  final String name;
  final int amount;
  final DateTime dueDate;
  final String repeat;
  final int leadDays;
  const ReminderData({
    required this.id,
    required this.name,
    required this.amount,
    required this.dueDate,
    required this.repeat,
    required this.leadDays,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['name'] = Variable<String>(name);
    map['amount'] = Variable<int>(amount);
    map['due_date'] = Variable<DateTime>(dueDate);
    map['repeat'] = Variable<String>(repeat);
    map['lead_days'] = Variable<int>(leadDays);
    return map;
  }

  RemindersCompanion toCompanion(bool nullToAbsent) {
    return RemindersCompanion(
      id: Value(id),
      name: Value(name),
      amount: Value(amount),
      dueDate: Value(dueDate),
      repeat: Value(repeat),
      leadDays: Value(leadDays),
    );
  }

  factory ReminderData.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return ReminderData(
      id: serializer.fromJson<int>(json['id']),
      name: serializer.fromJson<String>(json['name']),
      amount: serializer.fromJson<int>(json['amount']),
      dueDate: serializer.fromJson<DateTime>(json['dueDate']),
      repeat: serializer.fromJson<String>(json['repeat']),
      leadDays: serializer.fromJson<int>(json['leadDays']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'name': serializer.toJson<String>(name),
      'amount': serializer.toJson<int>(amount),
      'dueDate': serializer.toJson<DateTime>(dueDate),
      'repeat': serializer.toJson<String>(repeat),
      'leadDays': serializer.toJson<int>(leadDays),
    };
  }

  ReminderData copyWith({
    int? id,
    String? name,
    int? amount,
    DateTime? dueDate,
    String? repeat,
    int? leadDays,
  }) => ReminderData(
    id: id ?? this.id,
    name: name ?? this.name,
    amount: amount ?? this.amount,
    dueDate: dueDate ?? this.dueDate,
    repeat: repeat ?? this.repeat,
    leadDays: leadDays ?? this.leadDays,
  );
  ReminderData copyWithCompanion(RemindersCompanion data) {
    return ReminderData(
      id: data.id.present ? data.id.value : this.id,
      name: data.name.present ? data.name.value : this.name,
      amount: data.amount.present ? data.amount.value : this.amount,
      dueDate: data.dueDate.present ? data.dueDate.value : this.dueDate,
      repeat: data.repeat.present ? data.repeat.value : this.repeat,
      leadDays: data.leadDays.present ? data.leadDays.value : this.leadDays,
    );
  }

  @override
  String toString() {
    return (StringBuffer('ReminderData(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('amount: $amount, ')
          ..write('dueDate: $dueDate, ')
          ..write('repeat: $repeat, ')
          ..write('leadDays: $leadDays')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, name, amount, dueDate, repeat, leadDays);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is ReminderData &&
          other.id == this.id &&
          other.name == this.name &&
          other.amount == this.amount &&
          other.dueDate == this.dueDate &&
          other.repeat == this.repeat &&
          other.leadDays == this.leadDays);
}

class RemindersCompanion extends UpdateCompanion<ReminderData> {
  final Value<int> id;
  final Value<String> name;
  final Value<int> amount;
  final Value<DateTime> dueDate;
  final Value<String> repeat;
  final Value<int> leadDays;
  const RemindersCompanion({
    this.id = const Value.absent(),
    this.name = const Value.absent(),
    this.amount = const Value.absent(),
    this.dueDate = const Value.absent(),
    this.repeat = const Value.absent(),
    this.leadDays = const Value.absent(),
  });
  RemindersCompanion.insert({
    this.id = const Value.absent(),
    required String name,
    required int amount,
    required DateTime dueDate,
    required String repeat,
    required int leadDays,
  }) : name = Value(name),
       amount = Value(amount),
       dueDate = Value(dueDate),
       repeat = Value(repeat),
       leadDays = Value(leadDays);
  static Insertable<ReminderData> custom({
    Expression<int>? id,
    Expression<String>? name,
    Expression<int>? amount,
    Expression<DateTime>? dueDate,
    Expression<String>? repeat,
    Expression<int>? leadDays,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (name != null) 'name': name,
      if (amount != null) 'amount': amount,
      if (dueDate != null) 'due_date': dueDate,
      if (repeat != null) 'repeat': repeat,
      if (leadDays != null) 'lead_days': leadDays,
    });
  }

  RemindersCompanion copyWith({
    Value<int>? id,
    Value<String>? name,
    Value<int>? amount,
    Value<DateTime>? dueDate,
    Value<String>? repeat,
    Value<int>? leadDays,
  }) {
    return RemindersCompanion(
      id: id ?? this.id,
      name: name ?? this.name,
      amount: amount ?? this.amount,
      dueDate: dueDate ?? this.dueDate,
      repeat: repeat ?? this.repeat,
      leadDays: leadDays ?? this.leadDays,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (name.present) {
      map['name'] = Variable<String>(name.value);
    }
    if (amount.present) {
      map['amount'] = Variable<int>(amount.value);
    }
    if (dueDate.present) {
      map['due_date'] = Variable<DateTime>(dueDate.value);
    }
    if (repeat.present) {
      map['repeat'] = Variable<String>(repeat.value);
    }
    if (leadDays.present) {
      map['lead_days'] = Variable<int>(leadDays.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('RemindersCompanion(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('amount: $amount, ')
          ..write('dueDate: $dueDate, ')
          ..write('repeat: $repeat, ')
          ..write('leadDays: $leadDays')
          ..write(')'))
        .toString();
  }
}

class $DebtsTable extends Debts with TableInfo<$DebtsTable, DebtData> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $DebtsTable(this.attachedDatabase, [this._alias]);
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
  static const VerificationMeta _personNameMeta = const VerificationMeta(
    'personName',
  );
  @override
  late final GeneratedColumn<String> personName = GeneratedColumn<String>(
    'person_name',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _directionMeta = const VerificationMeta(
    'direction',
  );
  @override
  late final GeneratedColumn<String> direction = GeneratedColumn<String>(
    'direction',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _totalAmountMeta = const VerificationMeta(
    'totalAmount',
  );
  @override
  late final GeneratedColumn<int> totalAmount = GeneratedColumn<int>(
    'total_amount',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _dueDateMeta = const VerificationMeta(
    'dueDate',
  );
  @override
  late final GeneratedColumn<DateTime> dueDate = GeneratedColumn<DateTime>(
    'due_date',
    aliasedName,
    true,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _leadDaysMeta = const VerificationMeta(
    'leadDays',
  );
  @override
  late final GeneratedColumn<int> leadDays = GeneratedColumn<int>(
    'lead_days',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(2),
  );
  static const VerificationMeta _reminderEnabledMeta = const VerificationMeta(
    'reminderEnabled',
  );
  @override
  late final GeneratedColumn<bool> reminderEnabled = GeneratedColumn<bool>(
    'reminder_enabled',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("reminder_enabled" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _archivedMeta = const VerificationMeta(
    'archived',
  );
  @override
  late final GeneratedColumn<bool> archived = GeneratedColumn<bool>(
    'archived',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("archived" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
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
  static const VerificationMeta _updatedAtMeta = const VerificationMeta(
    'updatedAt',
  );
  @override
  late final GeneratedColumn<DateTime> updatedAt = GeneratedColumn<DateTime>(
    'updated_at',
    aliasedName,
    true,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    personName,
    direction,
    totalAmount,
    dueDate,
    leadDays,
    reminderEnabled,
    archived,
    createdAt,
    updatedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'debts';
  @override
  VerificationContext validateIntegrity(
    Insertable<DebtData> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('person_name')) {
      context.handle(
        _personNameMeta,
        personName.isAcceptableOrUnknown(data['person_name']!, _personNameMeta),
      );
    } else if (isInserting) {
      context.missing(_personNameMeta);
    }
    if (data.containsKey('direction')) {
      context.handle(
        _directionMeta,
        direction.isAcceptableOrUnknown(data['direction']!, _directionMeta),
      );
    } else if (isInserting) {
      context.missing(_directionMeta);
    }
    if (data.containsKey('total_amount')) {
      context.handle(
        _totalAmountMeta,
        totalAmount.isAcceptableOrUnknown(
          data['total_amount']!,
          _totalAmountMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_totalAmountMeta);
    }
    if (data.containsKey('due_date')) {
      context.handle(
        _dueDateMeta,
        dueDate.isAcceptableOrUnknown(data['due_date']!, _dueDateMeta),
      );
    }
    if (data.containsKey('lead_days')) {
      context.handle(
        _leadDaysMeta,
        leadDays.isAcceptableOrUnknown(data['lead_days']!, _leadDaysMeta),
      );
    }
    if (data.containsKey('reminder_enabled')) {
      context.handle(
        _reminderEnabledMeta,
        reminderEnabled.isAcceptableOrUnknown(
          data['reminder_enabled']!,
          _reminderEnabledMeta,
        ),
      );
    }
    if (data.containsKey('archived')) {
      context.handle(
        _archivedMeta,
        archived.isAcceptableOrUnknown(data['archived']!, _archivedMeta),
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
    if (data.containsKey('updated_at')) {
      context.handle(
        _updatedAtMeta,
        updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  DebtData map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return DebtData(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      personName: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}person_name'],
      )!,
      direction: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}direction'],
      )!,
      totalAmount: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}total_amount'],
      )!,
      dueDate: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}due_date'],
      ),
      leadDays: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}lead_days'],
      )!,
      reminderEnabled: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}reminder_enabled'],
      )!,
      archived: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}archived'],
      )!,
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}created_at'],
      )!,
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}updated_at'],
      ),
    );
  }

  @override
  $DebtsTable createAlias(String alias) {
    return $DebtsTable(attachedDatabase, alias);
  }
}

class DebtData extends DataClass implements Insertable<DebtData> {
  final int id;
  final String personName;
  final String direction;
  final int totalAmount;
  final DateTime? dueDate;
  final int leadDays;
  final bool reminderEnabled;
  final bool archived;
  final DateTime createdAt;
  final DateTime? updatedAt;
  const DebtData({
    required this.id,
    required this.personName,
    required this.direction,
    required this.totalAmount,
    this.dueDate,
    required this.leadDays,
    required this.reminderEnabled,
    required this.archived,
    required this.createdAt,
    this.updatedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['person_name'] = Variable<String>(personName);
    map['direction'] = Variable<String>(direction);
    map['total_amount'] = Variable<int>(totalAmount);
    if (!nullToAbsent || dueDate != null) {
      map['due_date'] = Variable<DateTime>(dueDate);
    }
    map['lead_days'] = Variable<int>(leadDays);
    map['reminder_enabled'] = Variable<bool>(reminderEnabled);
    map['archived'] = Variable<bool>(archived);
    map['created_at'] = Variable<DateTime>(createdAt);
    if (!nullToAbsent || updatedAt != null) {
      map['updated_at'] = Variable<DateTime>(updatedAt);
    }
    return map;
  }

  DebtsCompanion toCompanion(bool nullToAbsent) {
    return DebtsCompanion(
      id: Value(id),
      personName: Value(personName),
      direction: Value(direction),
      totalAmount: Value(totalAmount),
      dueDate: dueDate == null && nullToAbsent
          ? const Value.absent()
          : Value(dueDate),
      leadDays: Value(leadDays),
      reminderEnabled: Value(reminderEnabled),
      archived: Value(archived),
      createdAt: Value(createdAt),
      updatedAt: updatedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(updatedAt),
    );
  }

  factory DebtData.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return DebtData(
      id: serializer.fromJson<int>(json['id']),
      personName: serializer.fromJson<String>(json['personName']),
      direction: serializer.fromJson<String>(json['direction']),
      totalAmount: serializer.fromJson<int>(json['totalAmount']),
      dueDate: serializer.fromJson<DateTime?>(json['dueDate']),
      leadDays: serializer.fromJson<int>(json['leadDays']),
      reminderEnabled: serializer.fromJson<bool>(json['reminderEnabled']),
      archived: serializer.fromJson<bool>(json['archived']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
      updatedAt: serializer.fromJson<DateTime?>(json['updatedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'personName': serializer.toJson<String>(personName),
      'direction': serializer.toJson<String>(direction),
      'totalAmount': serializer.toJson<int>(totalAmount),
      'dueDate': serializer.toJson<DateTime?>(dueDate),
      'leadDays': serializer.toJson<int>(leadDays),
      'reminderEnabled': serializer.toJson<bool>(reminderEnabled),
      'archived': serializer.toJson<bool>(archived),
      'createdAt': serializer.toJson<DateTime>(createdAt),
      'updatedAt': serializer.toJson<DateTime?>(updatedAt),
    };
  }

  DebtData copyWith({
    int? id,
    String? personName,
    String? direction,
    int? totalAmount,
    Value<DateTime?> dueDate = const Value.absent(),
    int? leadDays,
    bool? reminderEnabled,
    bool? archived,
    DateTime? createdAt,
    Value<DateTime?> updatedAt = const Value.absent(),
  }) => DebtData(
    id: id ?? this.id,
    personName: personName ?? this.personName,
    direction: direction ?? this.direction,
    totalAmount: totalAmount ?? this.totalAmount,
    dueDate: dueDate.present ? dueDate.value : this.dueDate,
    leadDays: leadDays ?? this.leadDays,
    reminderEnabled: reminderEnabled ?? this.reminderEnabled,
    archived: archived ?? this.archived,
    createdAt: createdAt ?? this.createdAt,
    updatedAt: updatedAt.present ? updatedAt.value : this.updatedAt,
  );
  DebtData copyWithCompanion(DebtsCompanion data) {
    return DebtData(
      id: data.id.present ? data.id.value : this.id,
      personName: data.personName.present
          ? data.personName.value
          : this.personName,
      direction: data.direction.present ? data.direction.value : this.direction,
      totalAmount: data.totalAmount.present
          ? data.totalAmount.value
          : this.totalAmount,
      dueDate: data.dueDate.present ? data.dueDate.value : this.dueDate,
      leadDays: data.leadDays.present ? data.leadDays.value : this.leadDays,
      reminderEnabled: data.reminderEnabled.present
          ? data.reminderEnabled.value
          : this.reminderEnabled,
      archived: data.archived.present ? data.archived.value : this.archived,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('DebtData(')
          ..write('id: $id, ')
          ..write('personName: $personName, ')
          ..write('direction: $direction, ')
          ..write('totalAmount: $totalAmount, ')
          ..write('dueDate: $dueDate, ')
          ..write('leadDays: $leadDays, ')
          ..write('reminderEnabled: $reminderEnabled, ')
          ..write('archived: $archived, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    personName,
    direction,
    totalAmount,
    dueDate,
    leadDays,
    reminderEnabled,
    archived,
    createdAt,
    updatedAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is DebtData &&
          other.id == this.id &&
          other.personName == this.personName &&
          other.direction == this.direction &&
          other.totalAmount == this.totalAmount &&
          other.dueDate == this.dueDate &&
          other.leadDays == this.leadDays &&
          other.reminderEnabled == this.reminderEnabled &&
          other.archived == this.archived &&
          other.createdAt == this.createdAt &&
          other.updatedAt == this.updatedAt);
}

class DebtsCompanion extends UpdateCompanion<DebtData> {
  final Value<int> id;
  final Value<String> personName;
  final Value<String> direction;
  final Value<int> totalAmount;
  final Value<DateTime?> dueDate;
  final Value<int> leadDays;
  final Value<bool> reminderEnabled;
  final Value<bool> archived;
  final Value<DateTime> createdAt;
  final Value<DateTime?> updatedAt;
  const DebtsCompanion({
    this.id = const Value.absent(),
    this.personName = const Value.absent(),
    this.direction = const Value.absent(),
    this.totalAmount = const Value.absent(),
    this.dueDate = const Value.absent(),
    this.leadDays = const Value.absent(),
    this.reminderEnabled = const Value.absent(),
    this.archived = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.updatedAt = const Value.absent(),
  });
  DebtsCompanion.insert({
    this.id = const Value.absent(),
    required String personName,
    required String direction,
    required int totalAmount,
    this.dueDate = const Value.absent(),
    this.leadDays = const Value.absent(),
    this.reminderEnabled = const Value.absent(),
    this.archived = const Value.absent(),
    required DateTime createdAt,
    this.updatedAt = const Value.absent(),
  }) : personName = Value(personName),
       direction = Value(direction),
       totalAmount = Value(totalAmount),
       createdAt = Value(createdAt);
  static Insertable<DebtData> custom({
    Expression<int>? id,
    Expression<String>? personName,
    Expression<String>? direction,
    Expression<int>? totalAmount,
    Expression<DateTime>? dueDate,
    Expression<int>? leadDays,
    Expression<bool>? reminderEnabled,
    Expression<bool>? archived,
    Expression<DateTime>? createdAt,
    Expression<DateTime>? updatedAt,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (personName != null) 'person_name': personName,
      if (direction != null) 'direction': direction,
      if (totalAmount != null) 'total_amount': totalAmount,
      if (dueDate != null) 'due_date': dueDate,
      if (leadDays != null) 'lead_days': leadDays,
      if (reminderEnabled != null) 'reminder_enabled': reminderEnabled,
      if (archived != null) 'archived': archived,
      if (createdAt != null) 'created_at': createdAt,
      if (updatedAt != null) 'updated_at': updatedAt,
    });
  }

  DebtsCompanion copyWith({
    Value<int>? id,
    Value<String>? personName,
    Value<String>? direction,
    Value<int>? totalAmount,
    Value<DateTime?>? dueDate,
    Value<int>? leadDays,
    Value<bool>? reminderEnabled,
    Value<bool>? archived,
    Value<DateTime>? createdAt,
    Value<DateTime?>? updatedAt,
  }) {
    return DebtsCompanion(
      id: id ?? this.id,
      personName: personName ?? this.personName,
      direction: direction ?? this.direction,
      totalAmount: totalAmount ?? this.totalAmount,
      dueDate: dueDate ?? this.dueDate,
      leadDays: leadDays ?? this.leadDays,
      reminderEnabled: reminderEnabled ?? this.reminderEnabled,
      archived: archived ?? this.archived,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (personName.present) {
      map['person_name'] = Variable<String>(personName.value);
    }
    if (direction.present) {
      map['direction'] = Variable<String>(direction.value);
    }
    if (totalAmount.present) {
      map['total_amount'] = Variable<int>(totalAmount.value);
    }
    if (dueDate.present) {
      map['due_date'] = Variable<DateTime>(dueDate.value);
    }
    if (leadDays.present) {
      map['lead_days'] = Variable<int>(leadDays.value);
    }
    if (reminderEnabled.present) {
      map['reminder_enabled'] = Variable<bool>(reminderEnabled.value);
    }
    if (archived.present) {
      map['archived'] = Variable<bool>(archived.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<DateTime>(createdAt.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<DateTime>(updatedAt.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('DebtsCompanion(')
          ..write('id: $id, ')
          ..write('personName: $personName, ')
          ..write('direction: $direction, ')
          ..write('totalAmount: $totalAmount, ')
          ..write('dueDate: $dueDate, ')
          ..write('leadDays: $leadDays, ')
          ..write('reminderEnabled: $reminderEnabled, ')
          ..write('archived: $archived, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }
}

class $DebtPaymentsTable extends DebtPayments
    with TableInfo<$DebtPaymentsTable, DebtPaymentData> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $DebtPaymentsTable(this.attachedDatabase, [this._alias]);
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
  static const VerificationMeta _debtIdMeta = const VerificationMeta('debtId');
  @override
  late final GeneratedColumn<int> debtId = GeneratedColumn<int>(
    'debt_id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES debts (id)',
    ),
  );
  static const VerificationMeta _amountMeta = const VerificationMeta('amount');
  @override
  late final GeneratedColumn<int> amount = GeneratedColumn<int>(
    'amount',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _paidAtMeta = const VerificationMeta('paidAt');
  @override
  late final GeneratedColumn<DateTime> paidAt = GeneratedColumn<DateTime>(
    'paid_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _transactionIdMeta = const VerificationMeta(
    'transactionId',
  );
  @override
  late final GeneratedColumn<int> transactionId = GeneratedColumn<int>(
    'transaction_id',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES transactions (id)',
    ),
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    debtId,
    amount,
    paidAt,
    transactionId,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'debt_payments';
  @override
  VerificationContext validateIntegrity(
    Insertable<DebtPaymentData> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('debt_id')) {
      context.handle(
        _debtIdMeta,
        debtId.isAcceptableOrUnknown(data['debt_id']!, _debtIdMeta),
      );
    } else if (isInserting) {
      context.missing(_debtIdMeta);
    }
    if (data.containsKey('amount')) {
      context.handle(
        _amountMeta,
        amount.isAcceptableOrUnknown(data['amount']!, _amountMeta),
      );
    } else if (isInserting) {
      context.missing(_amountMeta);
    }
    if (data.containsKey('paid_at')) {
      context.handle(
        _paidAtMeta,
        paidAt.isAcceptableOrUnknown(data['paid_at']!, _paidAtMeta),
      );
    } else if (isInserting) {
      context.missing(_paidAtMeta);
    }
    if (data.containsKey('transaction_id')) {
      context.handle(
        _transactionIdMeta,
        transactionId.isAcceptableOrUnknown(
          data['transaction_id']!,
          _transactionIdMeta,
        ),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  DebtPaymentData map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return DebtPaymentData(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      debtId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}debt_id'],
      )!,
      amount: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}amount'],
      )!,
      paidAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}paid_at'],
      )!,
      transactionId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}transaction_id'],
      ),
    );
  }

  @override
  $DebtPaymentsTable createAlias(String alias) {
    return $DebtPaymentsTable(attachedDatabase, alias);
  }
}

class DebtPaymentData extends DataClass implements Insertable<DebtPaymentData> {
  final int id;
  final int debtId;
  final int amount;
  final DateTime paidAt;
  final int? transactionId;
  const DebtPaymentData({
    required this.id,
    required this.debtId,
    required this.amount,
    required this.paidAt,
    this.transactionId,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['debt_id'] = Variable<int>(debtId);
    map['amount'] = Variable<int>(amount);
    map['paid_at'] = Variable<DateTime>(paidAt);
    if (!nullToAbsent || transactionId != null) {
      map['transaction_id'] = Variable<int>(transactionId);
    }
    return map;
  }

  DebtPaymentsCompanion toCompanion(bool nullToAbsent) {
    return DebtPaymentsCompanion(
      id: Value(id),
      debtId: Value(debtId),
      amount: Value(amount),
      paidAt: Value(paidAt),
      transactionId: transactionId == null && nullToAbsent
          ? const Value.absent()
          : Value(transactionId),
    );
  }

  factory DebtPaymentData.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return DebtPaymentData(
      id: serializer.fromJson<int>(json['id']),
      debtId: serializer.fromJson<int>(json['debtId']),
      amount: serializer.fromJson<int>(json['amount']),
      paidAt: serializer.fromJson<DateTime>(json['paidAt']),
      transactionId: serializer.fromJson<int?>(json['transactionId']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'debtId': serializer.toJson<int>(debtId),
      'amount': serializer.toJson<int>(amount),
      'paidAt': serializer.toJson<DateTime>(paidAt),
      'transactionId': serializer.toJson<int?>(transactionId),
    };
  }

  DebtPaymentData copyWith({
    int? id,
    int? debtId,
    int? amount,
    DateTime? paidAt,
    Value<int?> transactionId = const Value.absent(),
  }) => DebtPaymentData(
    id: id ?? this.id,
    debtId: debtId ?? this.debtId,
    amount: amount ?? this.amount,
    paidAt: paidAt ?? this.paidAt,
    transactionId: transactionId.present
        ? transactionId.value
        : this.transactionId,
  );
  DebtPaymentData copyWithCompanion(DebtPaymentsCompanion data) {
    return DebtPaymentData(
      id: data.id.present ? data.id.value : this.id,
      debtId: data.debtId.present ? data.debtId.value : this.debtId,
      amount: data.amount.present ? data.amount.value : this.amount,
      paidAt: data.paidAt.present ? data.paidAt.value : this.paidAt,
      transactionId: data.transactionId.present
          ? data.transactionId.value
          : this.transactionId,
    );
  }

  @override
  String toString() {
    return (StringBuffer('DebtPaymentData(')
          ..write('id: $id, ')
          ..write('debtId: $debtId, ')
          ..write('amount: $amount, ')
          ..write('paidAt: $paidAt, ')
          ..write('transactionId: $transactionId')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, debtId, amount, paidAt, transactionId);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is DebtPaymentData &&
          other.id == this.id &&
          other.debtId == this.debtId &&
          other.amount == this.amount &&
          other.paidAt == this.paidAt &&
          other.transactionId == this.transactionId);
}

class DebtPaymentsCompanion extends UpdateCompanion<DebtPaymentData> {
  final Value<int> id;
  final Value<int> debtId;
  final Value<int> amount;
  final Value<DateTime> paidAt;
  final Value<int?> transactionId;
  const DebtPaymentsCompanion({
    this.id = const Value.absent(),
    this.debtId = const Value.absent(),
    this.amount = const Value.absent(),
    this.paidAt = const Value.absent(),
    this.transactionId = const Value.absent(),
  });
  DebtPaymentsCompanion.insert({
    this.id = const Value.absent(),
    required int debtId,
    required int amount,
    required DateTime paidAt,
    this.transactionId = const Value.absent(),
  }) : debtId = Value(debtId),
       amount = Value(amount),
       paidAt = Value(paidAt);
  static Insertable<DebtPaymentData> custom({
    Expression<int>? id,
    Expression<int>? debtId,
    Expression<int>? amount,
    Expression<DateTime>? paidAt,
    Expression<int>? transactionId,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (debtId != null) 'debt_id': debtId,
      if (amount != null) 'amount': amount,
      if (paidAt != null) 'paid_at': paidAt,
      if (transactionId != null) 'transaction_id': transactionId,
    });
  }

  DebtPaymentsCompanion copyWith({
    Value<int>? id,
    Value<int>? debtId,
    Value<int>? amount,
    Value<DateTime>? paidAt,
    Value<int?>? transactionId,
  }) {
    return DebtPaymentsCompanion(
      id: id ?? this.id,
      debtId: debtId ?? this.debtId,
      amount: amount ?? this.amount,
      paidAt: paidAt ?? this.paidAt,
      transactionId: transactionId ?? this.transactionId,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (debtId.present) {
      map['debt_id'] = Variable<int>(debtId.value);
    }
    if (amount.present) {
      map['amount'] = Variable<int>(amount.value);
    }
    if (paidAt.present) {
      map['paid_at'] = Variable<DateTime>(paidAt.value);
    }
    if (transactionId.present) {
      map['transaction_id'] = Variable<int>(transactionId.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('DebtPaymentsCompanion(')
          ..write('id: $id, ')
          ..write('debtId: $debtId, ')
          ..write('amount: $amount, ')
          ..write('paidAt: $paidAt, ')
          ..write('transactionId: $transactionId')
          ..write(')'))
        .toString();
  }
}

class $ExpectedIncomePlansTable extends ExpectedIncomePlans
    with TableInfo<$ExpectedIncomePlansTable, ExpectedIncomePlanData> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $ExpectedIncomePlansTable(this.attachedDatabase, [this._alias]);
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
  static const VerificationMeta _nameMeta = const VerificationMeta('name');
  @override
  late final GeneratedColumn<String> name = GeneratedColumn<String>(
    'name',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _amountMeta = const VerificationMeta('amount');
  @override
  late final GeneratedColumn<int> amount = GeneratedColumn<int>(
    'amount',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _frequencyMeta = const VerificationMeta(
    'frequency',
  );
  @override
  late final GeneratedColumn<String> frequency = GeneratedColumn<String>(
    'frequency',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _firstDueDateMeta = const VerificationMeta(
    'firstDueDate',
  );
  @override
  late final GeneratedColumn<DateTime> firstDueDate = GeneratedColumn<DateTime>(
    'first_due_date',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _reminderEnabledMeta = const VerificationMeta(
    'reminderEnabled',
  );
  @override
  late final GeneratedColumn<bool> reminderEnabled = GeneratedColumn<bool>(
    'reminder_enabled',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("reminder_enabled" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _reminderOffsetDaysMeta =
      const VerificationMeta('reminderOffsetDays');
  @override
  late final GeneratedColumn<int> reminderOffsetDays = GeneratedColumn<int>(
    'reminder_offset_days',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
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
  static const VerificationMeta _deletedAtMeta = const VerificationMeta(
    'deletedAt',
  );
  @override
  late final GeneratedColumn<DateTime> deletedAt = GeneratedColumn<DateTime>(
    'deleted_at',
    aliasedName,
    true,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    name,
    amount,
    frequency,
    firstDueDate,
    reminderEnabled,
    reminderOffsetDays,
    createdAt,
    deletedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'expected_income_plans';
  @override
  VerificationContext validateIntegrity(
    Insertable<ExpectedIncomePlanData> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('name')) {
      context.handle(
        _nameMeta,
        name.isAcceptableOrUnknown(data['name']!, _nameMeta),
      );
    } else if (isInserting) {
      context.missing(_nameMeta);
    }
    if (data.containsKey('amount')) {
      context.handle(
        _amountMeta,
        amount.isAcceptableOrUnknown(data['amount']!, _amountMeta),
      );
    } else if (isInserting) {
      context.missing(_amountMeta);
    }
    if (data.containsKey('frequency')) {
      context.handle(
        _frequencyMeta,
        frequency.isAcceptableOrUnknown(data['frequency']!, _frequencyMeta),
      );
    } else if (isInserting) {
      context.missing(_frequencyMeta);
    }
    if (data.containsKey('first_due_date')) {
      context.handle(
        _firstDueDateMeta,
        firstDueDate.isAcceptableOrUnknown(
          data['first_due_date']!,
          _firstDueDateMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_firstDueDateMeta);
    }
    if (data.containsKey('reminder_enabled')) {
      context.handle(
        _reminderEnabledMeta,
        reminderEnabled.isAcceptableOrUnknown(
          data['reminder_enabled']!,
          _reminderEnabledMeta,
        ),
      );
    }
    if (data.containsKey('reminder_offset_days')) {
      context.handle(
        _reminderOffsetDaysMeta,
        reminderOffsetDays.isAcceptableOrUnknown(
          data['reminder_offset_days']!,
          _reminderOffsetDaysMeta,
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
    if (data.containsKey('deleted_at')) {
      context.handle(
        _deletedAtMeta,
        deletedAt.isAcceptableOrUnknown(data['deleted_at']!, _deletedAtMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  ExpectedIncomePlanData map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return ExpectedIncomePlanData(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      name: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}name'],
      )!,
      amount: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}amount'],
      )!,
      frequency: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}frequency'],
      )!,
      firstDueDate: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}first_due_date'],
      )!,
      reminderEnabled: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}reminder_enabled'],
      )!,
      reminderOffsetDays: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}reminder_offset_days'],
      )!,
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}created_at'],
      )!,
      deletedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}deleted_at'],
      ),
    );
  }

  @override
  $ExpectedIncomePlansTable createAlias(String alias) {
    return $ExpectedIncomePlansTable(attachedDatabase, alias);
  }
}

class ExpectedIncomePlanData extends DataClass
    implements Insertable<ExpectedIncomePlanData> {
  final int id;
  final String name;
  final int amount;
  final String frequency;
  final DateTime firstDueDate;
  final bool reminderEnabled;
  final int reminderOffsetDays;
  final DateTime createdAt;
  final DateTime? deletedAt;
  const ExpectedIncomePlanData({
    required this.id,
    required this.name,
    required this.amount,
    required this.frequency,
    required this.firstDueDate,
    required this.reminderEnabled,
    required this.reminderOffsetDays,
    required this.createdAt,
    this.deletedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['name'] = Variable<String>(name);
    map['amount'] = Variable<int>(amount);
    map['frequency'] = Variable<String>(frequency);
    map['first_due_date'] = Variable<DateTime>(firstDueDate);
    map['reminder_enabled'] = Variable<bool>(reminderEnabled);
    map['reminder_offset_days'] = Variable<int>(reminderOffsetDays);
    map['created_at'] = Variable<DateTime>(createdAt);
    if (!nullToAbsent || deletedAt != null) {
      map['deleted_at'] = Variable<DateTime>(deletedAt);
    }
    return map;
  }

  ExpectedIncomePlansCompanion toCompanion(bool nullToAbsent) {
    return ExpectedIncomePlansCompanion(
      id: Value(id),
      name: Value(name),
      amount: Value(amount),
      frequency: Value(frequency),
      firstDueDate: Value(firstDueDate),
      reminderEnabled: Value(reminderEnabled),
      reminderOffsetDays: Value(reminderOffsetDays),
      createdAt: Value(createdAt),
      deletedAt: deletedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(deletedAt),
    );
  }

  factory ExpectedIncomePlanData.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return ExpectedIncomePlanData(
      id: serializer.fromJson<int>(json['id']),
      name: serializer.fromJson<String>(json['name']),
      amount: serializer.fromJson<int>(json['amount']),
      frequency: serializer.fromJson<String>(json['frequency']),
      firstDueDate: serializer.fromJson<DateTime>(json['firstDueDate']),
      reminderEnabled: serializer.fromJson<bool>(json['reminderEnabled']),
      reminderOffsetDays: serializer.fromJson<int>(json['reminderOffsetDays']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
      deletedAt: serializer.fromJson<DateTime?>(json['deletedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'name': serializer.toJson<String>(name),
      'amount': serializer.toJson<int>(amount),
      'frequency': serializer.toJson<String>(frequency),
      'firstDueDate': serializer.toJson<DateTime>(firstDueDate),
      'reminderEnabled': serializer.toJson<bool>(reminderEnabled),
      'reminderOffsetDays': serializer.toJson<int>(reminderOffsetDays),
      'createdAt': serializer.toJson<DateTime>(createdAt),
      'deletedAt': serializer.toJson<DateTime?>(deletedAt),
    };
  }

  ExpectedIncomePlanData copyWith({
    int? id,
    String? name,
    int? amount,
    String? frequency,
    DateTime? firstDueDate,
    bool? reminderEnabled,
    int? reminderOffsetDays,
    DateTime? createdAt,
    Value<DateTime?> deletedAt = const Value.absent(),
  }) => ExpectedIncomePlanData(
    id: id ?? this.id,
    name: name ?? this.name,
    amount: amount ?? this.amount,
    frequency: frequency ?? this.frequency,
    firstDueDate: firstDueDate ?? this.firstDueDate,
    reminderEnabled: reminderEnabled ?? this.reminderEnabled,
    reminderOffsetDays: reminderOffsetDays ?? this.reminderOffsetDays,
    createdAt: createdAt ?? this.createdAt,
    deletedAt: deletedAt.present ? deletedAt.value : this.deletedAt,
  );
  ExpectedIncomePlanData copyWithCompanion(ExpectedIncomePlansCompanion data) {
    return ExpectedIncomePlanData(
      id: data.id.present ? data.id.value : this.id,
      name: data.name.present ? data.name.value : this.name,
      amount: data.amount.present ? data.amount.value : this.amount,
      frequency: data.frequency.present ? data.frequency.value : this.frequency,
      firstDueDate: data.firstDueDate.present
          ? data.firstDueDate.value
          : this.firstDueDate,
      reminderEnabled: data.reminderEnabled.present
          ? data.reminderEnabled.value
          : this.reminderEnabled,
      reminderOffsetDays: data.reminderOffsetDays.present
          ? data.reminderOffsetDays.value
          : this.reminderOffsetDays,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      deletedAt: data.deletedAt.present ? data.deletedAt.value : this.deletedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('ExpectedIncomePlanData(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('amount: $amount, ')
          ..write('frequency: $frequency, ')
          ..write('firstDueDate: $firstDueDate, ')
          ..write('reminderEnabled: $reminderEnabled, ')
          ..write('reminderOffsetDays: $reminderOffsetDays, ')
          ..write('createdAt: $createdAt, ')
          ..write('deletedAt: $deletedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    name,
    amount,
    frequency,
    firstDueDate,
    reminderEnabled,
    reminderOffsetDays,
    createdAt,
    deletedAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is ExpectedIncomePlanData &&
          other.id == this.id &&
          other.name == this.name &&
          other.amount == this.amount &&
          other.frequency == this.frequency &&
          other.firstDueDate == this.firstDueDate &&
          other.reminderEnabled == this.reminderEnabled &&
          other.reminderOffsetDays == this.reminderOffsetDays &&
          other.createdAt == this.createdAt &&
          other.deletedAt == this.deletedAt);
}

class ExpectedIncomePlansCompanion
    extends UpdateCompanion<ExpectedIncomePlanData> {
  final Value<int> id;
  final Value<String> name;
  final Value<int> amount;
  final Value<String> frequency;
  final Value<DateTime> firstDueDate;
  final Value<bool> reminderEnabled;
  final Value<int> reminderOffsetDays;
  final Value<DateTime> createdAt;
  final Value<DateTime?> deletedAt;
  const ExpectedIncomePlansCompanion({
    this.id = const Value.absent(),
    this.name = const Value.absent(),
    this.amount = const Value.absent(),
    this.frequency = const Value.absent(),
    this.firstDueDate = const Value.absent(),
    this.reminderEnabled = const Value.absent(),
    this.reminderOffsetDays = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.deletedAt = const Value.absent(),
  });
  ExpectedIncomePlansCompanion.insert({
    this.id = const Value.absent(),
    required String name,
    required int amount,
    required String frequency,
    required DateTime firstDueDate,
    this.reminderEnabled = const Value.absent(),
    this.reminderOffsetDays = const Value.absent(),
    required DateTime createdAt,
    this.deletedAt = const Value.absent(),
  }) : name = Value(name),
       amount = Value(amount),
       frequency = Value(frequency),
       firstDueDate = Value(firstDueDate),
       createdAt = Value(createdAt);
  static Insertable<ExpectedIncomePlanData> custom({
    Expression<int>? id,
    Expression<String>? name,
    Expression<int>? amount,
    Expression<String>? frequency,
    Expression<DateTime>? firstDueDate,
    Expression<bool>? reminderEnabled,
    Expression<int>? reminderOffsetDays,
    Expression<DateTime>? createdAt,
    Expression<DateTime>? deletedAt,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (name != null) 'name': name,
      if (amount != null) 'amount': amount,
      if (frequency != null) 'frequency': frequency,
      if (firstDueDate != null) 'first_due_date': firstDueDate,
      if (reminderEnabled != null) 'reminder_enabled': reminderEnabled,
      if (reminderOffsetDays != null)
        'reminder_offset_days': reminderOffsetDays,
      if (createdAt != null) 'created_at': createdAt,
      if (deletedAt != null) 'deleted_at': deletedAt,
    });
  }

  ExpectedIncomePlansCompanion copyWith({
    Value<int>? id,
    Value<String>? name,
    Value<int>? amount,
    Value<String>? frequency,
    Value<DateTime>? firstDueDate,
    Value<bool>? reminderEnabled,
    Value<int>? reminderOffsetDays,
    Value<DateTime>? createdAt,
    Value<DateTime?>? deletedAt,
  }) {
    return ExpectedIncomePlansCompanion(
      id: id ?? this.id,
      name: name ?? this.name,
      amount: amount ?? this.amount,
      frequency: frequency ?? this.frequency,
      firstDueDate: firstDueDate ?? this.firstDueDate,
      reminderEnabled: reminderEnabled ?? this.reminderEnabled,
      reminderOffsetDays: reminderOffsetDays ?? this.reminderOffsetDays,
      createdAt: createdAt ?? this.createdAt,
      deletedAt: deletedAt ?? this.deletedAt,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (name.present) {
      map['name'] = Variable<String>(name.value);
    }
    if (amount.present) {
      map['amount'] = Variable<int>(amount.value);
    }
    if (frequency.present) {
      map['frequency'] = Variable<String>(frequency.value);
    }
    if (firstDueDate.present) {
      map['first_due_date'] = Variable<DateTime>(firstDueDate.value);
    }
    if (reminderEnabled.present) {
      map['reminder_enabled'] = Variable<bool>(reminderEnabled.value);
    }
    if (reminderOffsetDays.present) {
      map['reminder_offset_days'] = Variable<int>(reminderOffsetDays.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<DateTime>(createdAt.value);
    }
    if (deletedAt.present) {
      map['deleted_at'] = Variable<DateTime>(deletedAt.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('ExpectedIncomePlansCompanion(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('amount: $amount, ')
          ..write('frequency: $frequency, ')
          ..write('firstDueDate: $firstDueDate, ')
          ..write('reminderEnabled: $reminderEnabled, ')
          ..write('reminderOffsetDays: $reminderOffsetDays, ')
          ..write('createdAt: $createdAt, ')
          ..write('deletedAt: $deletedAt')
          ..write(')'))
        .toString();
  }
}

class $ExpectedIncomeReceiptsTable extends ExpectedIncomeReceipts
    with TableInfo<$ExpectedIncomeReceiptsTable, ExpectedIncomeReceiptData> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $ExpectedIncomeReceiptsTable(this.attachedDatabase, [this._alias]);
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
  static const VerificationMeta _planIdMeta = const VerificationMeta('planId');
  @override
  late final GeneratedColumn<int> planId = GeneratedColumn<int>(
    'plan_id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES expected_income_plans (id)',
    ),
  );
  static const VerificationMeta _dueDateMeta = const VerificationMeta(
    'dueDate',
  );
  @override
  late final GeneratedColumn<DateTime> dueDate = GeneratedColumn<DateTime>(
    'due_date',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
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
  static const VerificationMeta _receivedAmountMeta = const VerificationMeta(
    'receivedAmount',
  );
  @override
  late final GeneratedColumn<int> receivedAmount = GeneratedColumn<int>(
    'received_amount',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _receivedAtMeta = const VerificationMeta(
    'receivedAt',
  );
  @override
  late final GeneratedColumn<DateTime> receivedAt = GeneratedColumn<DateTime>(
    'received_at',
    aliasedName,
    true,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _transactionIdMeta = const VerificationMeta(
    'transactionId',
  );
  @override
  late final GeneratedColumn<int> transactionId = GeneratedColumn<int>(
    'transaction_id',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES transactions (id)',
    ),
  );
  static const VerificationMeta _nextDueDateMeta = const VerificationMeta(
    'nextDueDate',
  );
  @override
  late final GeneratedColumn<DateTime> nextDueDate = GeneratedColumn<DateTime>(
    'next_due_date',
    aliasedName,
    true,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    planId,
    dueDate,
    status,
    receivedAmount,
    receivedAt,
    transactionId,
    nextDueDate,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'expected_income_receipts';
  @override
  VerificationContext validateIntegrity(
    Insertable<ExpectedIncomeReceiptData> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('plan_id')) {
      context.handle(
        _planIdMeta,
        planId.isAcceptableOrUnknown(data['plan_id']!, _planIdMeta),
      );
    } else if (isInserting) {
      context.missing(_planIdMeta);
    }
    if (data.containsKey('due_date')) {
      context.handle(
        _dueDateMeta,
        dueDate.isAcceptableOrUnknown(data['due_date']!, _dueDateMeta),
      );
    } else if (isInserting) {
      context.missing(_dueDateMeta);
    }
    if (data.containsKey('status')) {
      context.handle(
        _statusMeta,
        status.isAcceptableOrUnknown(data['status']!, _statusMeta),
      );
    } else if (isInserting) {
      context.missing(_statusMeta);
    }
    if (data.containsKey('received_amount')) {
      context.handle(
        _receivedAmountMeta,
        receivedAmount.isAcceptableOrUnknown(
          data['received_amount']!,
          _receivedAmountMeta,
        ),
      );
    }
    if (data.containsKey('received_at')) {
      context.handle(
        _receivedAtMeta,
        receivedAt.isAcceptableOrUnknown(data['received_at']!, _receivedAtMeta),
      );
    }
    if (data.containsKey('transaction_id')) {
      context.handle(
        _transactionIdMeta,
        transactionId.isAcceptableOrUnknown(
          data['transaction_id']!,
          _transactionIdMeta,
        ),
      );
    }
    if (data.containsKey('next_due_date')) {
      context.handle(
        _nextDueDateMeta,
        nextDueDate.isAcceptableOrUnknown(
          data['next_due_date']!,
          _nextDueDateMeta,
        ),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  ExpectedIncomeReceiptData map(
    Map<String, dynamic> data, {
    String? tablePrefix,
  }) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return ExpectedIncomeReceiptData(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      planId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}plan_id'],
      )!,
      dueDate: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}due_date'],
      )!,
      status: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}status'],
      )!,
      receivedAmount: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}received_amount'],
      ),
      receivedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}received_at'],
      ),
      transactionId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}transaction_id'],
      ),
      nextDueDate: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}next_due_date'],
      ),
    );
  }

  @override
  $ExpectedIncomeReceiptsTable createAlias(String alias) {
    return $ExpectedIncomeReceiptsTable(attachedDatabase, alias);
  }
}

class ExpectedIncomeReceiptData extends DataClass
    implements Insertable<ExpectedIncomeReceiptData> {
  final int id;
  final int planId;
  final DateTime dueDate;
  final String status;
  final int? receivedAmount;
  final DateTime? receivedAt;
  final int? transactionId;
  final DateTime? nextDueDate;
  const ExpectedIncomeReceiptData({
    required this.id,
    required this.planId,
    required this.dueDate,
    required this.status,
    this.receivedAmount,
    this.receivedAt,
    this.transactionId,
    this.nextDueDate,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['plan_id'] = Variable<int>(planId);
    map['due_date'] = Variable<DateTime>(dueDate);
    map['status'] = Variable<String>(status);
    if (!nullToAbsent || receivedAmount != null) {
      map['received_amount'] = Variable<int>(receivedAmount);
    }
    if (!nullToAbsent || receivedAt != null) {
      map['received_at'] = Variable<DateTime>(receivedAt);
    }
    if (!nullToAbsent || transactionId != null) {
      map['transaction_id'] = Variable<int>(transactionId);
    }
    if (!nullToAbsent || nextDueDate != null) {
      map['next_due_date'] = Variable<DateTime>(nextDueDate);
    }
    return map;
  }

  ExpectedIncomeReceiptsCompanion toCompanion(bool nullToAbsent) {
    return ExpectedIncomeReceiptsCompanion(
      id: Value(id),
      planId: Value(planId),
      dueDate: Value(dueDate),
      status: Value(status),
      receivedAmount: receivedAmount == null && nullToAbsent
          ? const Value.absent()
          : Value(receivedAmount),
      receivedAt: receivedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(receivedAt),
      transactionId: transactionId == null && nullToAbsent
          ? const Value.absent()
          : Value(transactionId),
      nextDueDate: nextDueDate == null && nullToAbsent
          ? const Value.absent()
          : Value(nextDueDate),
    );
  }

  factory ExpectedIncomeReceiptData.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return ExpectedIncomeReceiptData(
      id: serializer.fromJson<int>(json['id']),
      planId: serializer.fromJson<int>(json['planId']),
      dueDate: serializer.fromJson<DateTime>(json['dueDate']),
      status: serializer.fromJson<String>(json['status']),
      receivedAmount: serializer.fromJson<int?>(json['receivedAmount']),
      receivedAt: serializer.fromJson<DateTime?>(json['receivedAt']),
      transactionId: serializer.fromJson<int?>(json['transactionId']),
      nextDueDate: serializer.fromJson<DateTime?>(json['nextDueDate']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'planId': serializer.toJson<int>(planId),
      'dueDate': serializer.toJson<DateTime>(dueDate),
      'status': serializer.toJson<String>(status),
      'receivedAmount': serializer.toJson<int?>(receivedAmount),
      'receivedAt': serializer.toJson<DateTime?>(receivedAt),
      'transactionId': serializer.toJson<int?>(transactionId),
      'nextDueDate': serializer.toJson<DateTime?>(nextDueDate),
    };
  }

  ExpectedIncomeReceiptData copyWith({
    int? id,
    int? planId,
    DateTime? dueDate,
    String? status,
    Value<int?> receivedAmount = const Value.absent(),
    Value<DateTime?> receivedAt = const Value.absent(),
    Value<int?> transactionId = const Value.absent(),
    Value<DateTime?> nextDueDate = const Value.absent(),
  }) => ExpectedIncomeReceiptData(
    id: id ?? this.id,
    planId: planId ?? this.planId,
    dueDate: dueDate ?? this.dueDate,
    status: status ?? this.status,
    receivedAmount: receivedAmount.present
        ? receivedAmount.value
        : this.receivedAmount,
    receivedAt: receivedAt.present ? receivedAt.value : this.receivedAt,
    transactionId: transactionId.present
        ? transactionId.value
        : this.transactionId,
    nextDueDate: nextDueDate.present ? nextDueDate.value : this.nextDueDate,
  );
  ExpectedIncomeReceiptData copyWithCompanion(
    ExpectedIncomeReceiptsCompanion data,
  ) {
    return ExpectedIncomeReceiptData(
      id: data.id.present ? data.id.value : this.id,
      planId: data.planId.present ? data.planId.value : this.planId,
      dueDate: data.dueDate.present ? data.dueDate.value : this.dueDate,
      status: data.status.present ? data.status.value : this.status,
      receivedAmount: data.receivedAmount.present
          ? data.receivedAmount.value
          : this.receivedAmount,
      receivedAt: data.receivedAt.present
          ? data.receivedAt.value
          : this.receivedAt,
      transactionId: data.transactionId.present
          ? data.transactionId.value
          : this.transactionId,
      nextDueDate: data.nextDueDate.present
          ? data.nextDueDate.value
          : this.nextDueDate,
    );
  }

  @override
  String toString() {
    return (StringBuffer('ExpectedIncomeReceiptData(')
          ..write('id: $id, ')
          ..write('planId: $planId, ')
          ..write('dueDate: $dueDate, ')
          ..write('status: $status, ')
          ..write('receivedAmount: $receivedAmount, ')
          ..write('receivedAt: $receivedAt, ')
          ..write('transactionId: $transactionId, ')
          ..write('nextDueDate: $nextDueDate')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    planId,
    dueDate,
    status,
    receivedAmount,
    receivedAt,
    transactionId,
    nextDueDate,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is ExpectedIncomeReceiptData &&
          other.id == this.id &&
          other.planId == this.planId &&
          other.dueDate == this.dueDate &&
          other.status == this.status &&
          other.receivedAmount == this.receivedAmount &&
          other.receivedAt == this.receivedAt &&
          other.transactionId == this.transactionId &&
          other.nextDueDate == this.nextDueDate);
}

class ExpectedIncomeReceiptsCompanion
    extends UpdateCompanion<ExpectedIncomeReceiptData> {
  final Value<int> id;
  final Value<int> planId;
  final Value<DateTime> dueDate;
  final Value<String> status;
  final Value<int?> receivedAmount;
  final Value<DateTime?> receivedAt;
  final Value<int?> transactionId;
  final Value<DateTime?> nextDueDate;
  const ExpectedIncomeReceiptsCompanion({
    this.id = const Value.absent(),
    this.planId = const Value.absent(),
    this.dueDate = const Value.absent(),
    this.status = const Value.absent(),
    this.receivedAmount = const Value.absent(),
    this.receivedAt = const Value.absent(),
    this.transactionId = const Value.absent(),
    this.nextDueDate = const Value.absent(),
  });
  ExpectedIncomeReceiptsCompanion.insert({
    this.id = const Value.absent(),
    required int planId,
    required DateTime dueDate,
    required String status,
    this.receivedAmount = const Value.absent(),
    this.receivedAt = const Value.absent(),
    this.transactionId = const Value.absent(),
    this.nextDueDate = const Value.absent(),
  }) : planId = Value(planId),
       dueDate = Value(dueDate),
       status = Value(status);
  static Insertable<ExpectedIncomeReceiptData> custom({
    Expression<int>? id,
    Expression<int>? planId,
    Expression<DateTime>? dueDate,
    Expression<String>? status,
    Expression<int>? receivedAmount,
    Expression<DateTime>? receivedAt,
    Expression<int>? transactionId,
    Expression<DateTime>? nextDueDate,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (planId != null) 'plan_id': planId,
      if (dueDate != null) 'due_date': dueDate,
      if (status != null) 'status': status,
      if (receivedAmount != null) 'received_amount': receivedAmount,
      if (receivedAt != null) 'received_at': receivedAt,
      if (transactionId != null) 'transaction_id': transactionId,
      if (nextDueDate != null) 'next_due_date': nextDueDate,
    });
  }

  ExpectedIncomeReceiptsCompanion copyWith({
    Value<int>? id,
    Value<int>? planId,
    Value<DateTime>? dueDate,
    Value<String>? status,
    Value<int?>? receivedAmount,
    Value<DateTime?>? receivedAt,
    Value<int?>? transactionId,
    Value<DateTime?>? nextDueDate,
  }) {
    return ExpectedIncomeReceiptsCompanion(
      id: id ?? this.id,
      planId: planId ?? this.planId,
      dueDate: dueDate ?? this.dueDate,
      status: status ?? this.status,
      receivedAmount: receivedAmount ?? this.receivedAmount,
      receivedAt: receivedAt ?? this.receivedAt,
      transactionId: transactionId ?? this.transactionId,
      nextDueDate: nextDueDate ?? this.nextDueDate,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (planId.present) {
      map['plan_id'] = Variable<int>(planId.value);
    }
    if (dueDate.present) {
      map['due_date'] = Variable<DateTime>(dueDate.value);
    }
    if (status.present) {
      map['status'] = Variable<String>(status.value);
    }
    if (receivedAmount.present) {
      map['received_amount'] = Variable<int>(receivedAmount.value);
    }
    if (receivedAt.present) {
      map['received_at'] = Variable<DateTime>(receivedAt.value);
    }
    if (transactionId.present) {
      map['transaction_id'] = Variable<int>(transactionId.value);
    }
    if (nextDueDate.present) {
      map['next_due_date'] = Variable<DateTime>(nextDueDate.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('ExpectedIncomeReceiptsCompanion(')
          ..write('id: $id, ')
          ..write('planId: $planId, ')
          ..write('dueDate: $dueDate, ')
          ..write('status: $status, ')
          ..write('receivedAmount: $receivedAmount, ')
          ..write('receivedAt: $receivedAt, ')
          ..write('transactionId: $transactionId, ')
          ..write('nextDueDate: $nextDueDate')
          ..write(')'))
        .toString();
  }
}

class $ExpectedIncomeReceiptPartsTable extends ExpectedIncomeReceiptParts
    with
        TableInfo<
          $ExpectedIncomeReceiptPartsTable,
          ExpectedIncomeReceiptPartData
        > {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $ExpectedIncomeReceiptPartsTable(this.attachedDatabase, [this._alias]);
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
  static const VerificationMeta _receiptIdMeta = const VerificationMeta(
    'receiptId',
  );
  @override
  late final GeneratedColumn<int> receiptId = GeneratedColumn<int>(
    'receipt_id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES expected_income_receipts (id)',
    ),
  );
  static const VerificationMeta _amountMeta = const VerificationMeta('amount');
  @override
  late final GeneratedColumn<int> amount = GeneratedColumn<int>(
    'amount',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _receivedAtMeta = const VerificationMeta(
    'receivedAt',
  );
  @override
  late final GeneratedColumn<DateTime> receivedAt = GeneratedColumn<DateTime>(
    'received_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _transactionIdMeta = const VerificationMeta(
    'transactionId',
  );
  @override
  late final GeneratedColumn<int> transactionId = GeneratedColumn<int>(
    'transaction_id',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES transactions (id)',
    ),
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    receiptId,
    amount,
    receivedAt,
    transactionId,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'expected_income_receipt_parts';
  @override
  VerificationContext validateIntegrity(
    Insertable<ExpectedIncomeReceiptPartData> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('receipt_id')) {
      context.handle(
        _receiptIdMeta,
        receiptId.isAcceptableOrUnknown(data['receipt_id']!, _receiptIdMeta),
      );
    } else if (isInserting) {
      context.missing(_receiptIdMeta);
    }
    if (data.containsKey('amount')) {
      context.handle(
        _amountMeta,
        amount.isAcceptableOrUnknown(data['amount']!, _amountMeta),
      );
    } else if (isInserting) {
      context.missing(_amountMeta);
    }
    if (data.containsKey('received_at')) {
      context.handle(
        _receivedAtMeta,
        receivedAt.isAcceptableOrUnknown(data['received_at']!, _receivedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_receivedAtMeta);
    }
    if (data.containsKey('transaction_id')) {
      context.handle(
        _transactionIdMeta,
        transactionId.isAcceptableOrUnknown(
          data['transaction_id']!,
          _transactionIdMeta,
        ),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  ExpectedIncomeReceiptPartData map(
    Map<String, dynamic> data, {
    String? tablePrefix,
  }) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return ExpectedIncomeReceiptPartData(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      receiptId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}receipt_id'],
      )!,
      amount: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}amount'],
      )!,
      receivedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}received_at'],
      )!,
      transactionId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}transaction_id'],
      ),
    );
  }

  @override
  $ExpectedIncomeReceiptPartsTable createAlias(String alias) {
    return $ExpectedIncomeReceiptPartsTable(attachedDatabase, alias);
  }
}

class ExpectedIncomeReceiptPartData extends DataClass
    implements Insertable<ExpectedIncomeReceiptPartData> {
  final int id;
  final int receiptId;
  final int amount;
  final DateTime receivedAt;
  final int? transactionId;
  const ExpectedIncomeReceiptPartData({
    required this.id,
    required this.receiptId,
    required this.amount,
    required this.receivedAt,
    this.transactionId,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['receipt_id'] = Variable<int>(receiptId);
    map['amount'] = Variable<int>(amount);
    map['received_at'] = Variable<DateTime>(receivedAt);
    if (!nullToAbsent || transactionId != null) {
      map['transaction_id'] = Variable<int>(transactionId);
    }
    return map;
  }

  ExpectedIncomeReceiptPartsCompanion toCompanion(bool nullToAbsent) {
    return ExpectedIncomeReceiptPartsCompanion(
      id: Value(id),
      receiptId: Value(receiptId),
      amount: Value(amount),
      receivedAt: Value(receivedAt),
      transactionId: transactionId == null && nullToAbsent
          ? const Value.absent()
          : Value(transactionId),
    );
  }

  factory ExpectedIncomeReceiptPartData.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return ExpectedIncomeReceiptPartData(
      id: serializer.fromJson<int>(json['id']),
      receiptId: serializer.fromJson<int>(json['receiptId']),
      amount: serializer.fromJson<int>(json['amount']),
      receivedAt: serializer.fromJson<DateTime>(json['receivedAt']),
      transactionId: serializer.fromJson<int?>(json['transactionId']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'receiptId': serializer.toJson<int>(receiptId),
      'amount': serializer.toJson<int>(amount),
      'receivedAt': serializer.toJson<DateTime>(receivedAt),
      'transactionId': serializer.toJson<int?>(transactionId),
    };
  }

  ExpectedIncomeReceiptPartData copyWith({
    int? id,
    int? receiptId,
    int? amount,
    DateTime? receivedAt,
    Value<int?> transactionId = const Value.absent(),
  }) => ExpectedIncomeReceiptPartData(
    id: id ?? this.id,
    receiptId: receiptId ?? this.receiptId,
    amount: amount ?? this.amount,
    receivedAt: receivedAt ?? this.receivedAt,
    transactionId: transactionId.present
        ? transactionId.value
        : this.transactionId,
  );
  ExpectedIncomeReceiptPartData copyWithCompanion(
    ExpectedIncomeReceiptPartsCompanion data,
  ) {
    return ExpectedIncomeReceiptPartData(
      id: data.id.present ? data.id.value : this.id,
      receiptId: data.receiptId.present ? data.receiptId.value : this.receiptId,
      amount: data.amount.present ? data.amount.value : this.amount,
      receivedAt: data.receivedAt.present
          ? data.receivedAt.value
          : this.receivedAt,
      transactionId: data.transactionId.present
          ? data.transactionId.value
          : this.transactionId,
    );
  }

  @override
  String toString() {
    return (StringBuffer('ExpectedIncomeReceiptPartData(')
          ..write('id: $id, ')
          ..write('receiptId: $receiptId, ')
          ..write('amount: $amount, ')
          ..write('receivedAt: $receivedAt, ')
          ..write('transactionId: $transactionId')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode =>
      Object.hash(id, receiptId, amount, receivedAt, transactionId);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is ExpectedIncomeReceiptPartData &&
          other.id == this.id &&
          other.receiptId == this.receiptId &&
          other.amount == this.amount &&
          other.receivedAt == this.receivedAt &&
          other.transactionId == this.transactionId);
}

class ExpectedIncomeReceiptPartsCompanion
    extends UpdateCompanion<ExpectedIncomeReceiptPartData> {
  final Value<int> id;
  final Value<int> receiptId;
  final Value<int> amount;
  final Value<DateTime> receivedAt;
  final Value<int?> transactionId;
  const ExpectedIncomeReceiptPartsCompanion({
    this.id = const Value.absent(),
    this.receiptId = const Value.absent(),
    this.amount = const Value.absent(),
    this.receivedAt = const Value.absent(),
    this.transactionId = const Value.absent(),
  });
  ExpectedIncomeReceiptPartsCompanion.insert({
    this.id = const Value.absent(),
    required int receiptId,
    required int amount,
    required DateTime receivedAt,
    this.transactionId = const Value.absent(),
  }) : receiptId = Value(receiptId),
       amount = Value(amount),
       receivedAt = Value(receivedAt);
  static Insertable<ExpectedIncomeReceiptPartData> custom({
    Expression<int>? id,
    Expression<int>? receiptId,
    Expression<int>? amount,
    Expression<DateTime>? receivedAt,
    Expression<int>? transactionId,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (receiptId != null) 'receipt_id': receiptId,
      if (amount != null) 'amount': amount,
      if (receivedAt != null) 'received_at': receivedAt,
      if (transactionId != null) 'transaction_id': transactionId,
    });
  }

  ExpectedIncomeReceiptPartsCompanion copyWith({
    Value<int>? id,
    Value<int>? receiptId,
    Value<int>? amount,
    Value<DateTime>? receivedAt,
    Value<int?>? transactionId,
  }) {
    return ExpectedIncomeReceiptPartsCompanion(
      id: id ?? this.id,
      receiptId: receiptId ?? this.receiptId,
      amount: amount ?? this.amount,
      receivedAt: receivedAt ?? this.receivedAt,
      transactionId: transactionId ?? this.transactionId,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (receiptId.present) {
      map['receipt_id'] = Variable<int>(receiptId.value);
    }
    if (amount.present) {
      map['amount'] = Variable<int>(amount.value);
    }
    if (receivedAt.present) {
      map['received_at'] = Variable<DateTime>(receivedAt.value);
    }
    if (transactionId.present) {
      map['transaction_id'] = Variable<int>(transactionId.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('ExpectedIncomeReceiptPartsCompanion(')
          ..write('id: $id, ')
          ..write('receiptId: $receiptId, ')
          ..write('amount: $amount, ')
          ..write('receivedAt: $receivedAt, ')
          ..write('transactionId: $transactionId')
          ..write(')'))
        .toString();
  }
}

class $GamaeyasTable extends Gamaeyas
    with TableInfo<$GamaeyasTable, GamaeyaData> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $GamaeyasTable(this.attachedDatabase, [this._alias]);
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
  static const VerificationMeta _nameMeta = const VerificationMeta('name');
  @override
  late final GeneratedColumn<String> name = GeneratedColumn<String>(
    'name',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _monthlyAmountMeta = const VerificationMeta(
    'monthlyAmount',
  );
  @override
  late final GeneratedColumn<double> monthlyAmount = GeneratedColumn<double>(
    'monthly_amount',
    aliasedName,
    false,
    type: DriftSqlType.double,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _totalMonthsMeta = const VerificationMeta(
    'totalMonths',
  );
  @override
  late final GeneratedColumn<int> totalMonths = GeneratedColumn<int>(
    'total_months',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _payoutTurnMeta = const VerificationMeta(
    'payoutTurn',
  );
  @override
  late final GeneratedColumn<int> payoutTurn = GeneratedColumn<int>(
    'payout_turn',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _startDateMeta = const VerificationMeta(
    'startDate',
  );
  @override
  late final GeneratedColumn<DateTime> startDate = GeneratedColumn<DateTime>(
    'start_date',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _payoutAmountMeta = const VerificationMeta(
    'payoutAmount',
  );
  @override
  late final GeneratedColumn<double> payoutAmount = GeneratedColumn<double>(
    'payout_amount',
    aliasedName,
    false,
    type: DriftSqlType.double,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _payoutTransactionIdMeta =
      const VerificationMeta('payoutTransactionId');
  @override
  late final GeneratedColumn<int> payoutTransactionId = GeneratedColumn<int>(
    'payout_transaction_id',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES transactions (id)',
    ),
  );
  static const VerificationMeta _cancelledAtMeta = const VerificationMeta(
    'cancelledAt',
  );
  @override
  late final GeneratedColumn<DateTime> cancelledAt = GeneratedColumn<DateTime>(
    'cancelled_at',
    aliasedName,
    true,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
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
    defaultValue: currentDateAndTime,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    name,
    monthlyAmount,
    totalMonths,
    payoutTurn,
    startDate,
    payoutAmount,
    payoutTransactionId,
    cancelledAt,
    createdAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'gamaeyas';
  @override
  VerificationContext validateIntegrity(
    Insertable<GamaeyaData> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('name')) {
      context.handle(
        _nameMeta,
        name.isAcceptableOrUnknown(data['name']!, _nameMeta),
      );
    } else if (isInserting) {
      context.missing(_nameMeta);
    }
    if (data.containsKey('monthly_amount')) {
      context.handle(
        _monthlyAmountMeta,
        monthlyAmount.isAcceptableOrUnknown(
          data['monthly_amount']!,
          _monthlyAmountMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_monthlyAmountMeta);
    }
    if (data.containsKey('total_months')) {
      context.handle(
        _totalMonthsMeta,
        totalMonths.isAcceptableOrUnknown(
          data['total_months']!,
          _totalMonthsMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_totalMonthsMeta);
    }
    if (data.containsKey('payout_turn')) {
      context.handle(
        _payoutTurnMeta,
        payoutTurn.isAcceptableOrUnknown(data['payout_turn']!, _payoutTurnMeta),
      );
    } else if (isInserting) {
      context.missing(_payoutTurnMeta);
    }
    if (data.containsKey('start_date')) {
      context.handle(
        _startDateMeta,
        startDate.isAcceptableOrUnknown(data['start_date']!, _startDateMeta),
      );
    } else if (isInserting) {
      context.missing(_startDateMeta);
    }
    if (data.containsKey('payout_amount')) {
      context.handle(
        _payoutAmountMeta,
        payoutAmount.isAcceptableOrUnknown(
          data['payout_amount']!,
          _payoutAmountMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_payoutAmountMeta);
    }
    if (data.containsKey('payout_transaction_id')) {
      context.handle(
        _payoutTransactionIdMeta,
        payoutTransactionId.isAcceptableOrUnknown(
          data['payout_transaction_id']!,
          _payoutTransactionIdMeta,
        ),
      );
    }
    if (data.containsKey('cancelled_at')) {
      context.handle(
        _cancelledAtMeta,
        cancelledAt.isAcceptableOrUnknown(
          data['cancelled_at']!,
          _cancelledAtMeta,
        ),
      );
    }
    if (data.containsKey('created_at')) {
      context.handle(
        _createdAtMeta,
        createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  GamaeyaData map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return GamaeyaData(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      name: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}name'],
      )!,
      monthlyAmount: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}monthly_amount'],
      )!,
      totalMonths: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}total_months'],
      )!,
      payoutTurn: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}payout_turn'],
      )!,
      startDate: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}start_date'],
      )!,
      payoutAmount: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}payout_amount'],
      )!,
      payoutTransactionId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}payout_transaction_id'],
      ),
      cancelledAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}cancelled_at'],
      ),
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}created_at'],
      )!,
    );
  }

  @override
  $GamaeyasTable createAlias(String alias) {
    return $GamaeyasTable(attachedDatabase, alias);
  }
}

class GamaeyaData extends DataClass implements Insertable<GamaeyaData> {
  final int id;
  final String name;
  final double monthlyAmount;
  final int totalMonths;
  final int payoutTurn;
  final DateTime startDate;
  final double payoutAmount;
  final int? payoutTransactionId;
  final DateTime? cancelledAt;
  final DateTime createdAt;
  const GamaeyaData({
    required this.id,
    required this.name,
    required this.monthlyAmount,
    required this.totalMonths,
    required this.payoutTurn,
    required this.startDate,
    required this.payoutAmount,
    this.payoutTransactionId,
    this.cancelledAt,
    required this.createdAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['name'] = Variable<String>(name);
    map['monthly_amount'] = Variable<double>(monthlyAmount);
    map['total_months'] = Variable<int>(totalMonths);
    map['payout_turn'] = Variable<int>(payoutTurn);
    map['start_date'] = Variable<DateTime>(startDate);
    map['payout_amount'] = Variable<double>(payoutAmount);
    if (!nullToAbsent || payoutTransactionId != null) {
      map['payout_transaction_id'] = Variable<int>(payoutTransactionId);
    }
    if (!nullToAbsent || cancelledAt != null) {
      map['cancelled_at'] = Variable<DateTime>(cancelledAt);
    }
    map['created_at'] = Variable<DateTime>(createdAt);
    return map;
  }

  GamaeyasCompanion toCompanion(bool nullToAbsent) {
    return GamaeyasCompanion(
      id: Value(id),
      name: Value(name),
      monthlyAmount: Value(monthlyAmount),
      totalMonths: Value(totalMonths),
      payoutTurn: Value(payoutTurn),
      startDate: Value(startDate),
      payoutAmount: Value(payoutAmount),
      payoutTransactionId: payoutTransactionId == null && nullToAbsent
          ? const Value.absent()
          : Value(payoutTransactionId),
      cancelledAt: cancelledAt == null && nullToAbsent
          ? const Value.absent()
          : Value(cancelledAt),
      createdAt: Value(createdAt),
    );
  }

  factory GamaeyaData.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return GamaeyaData(
      id: serializer.fromJson<int>(json['id']),
      name: serializer.fromJson<String>(json['name']),
      monthlyAmount: serializer.fromJson<double>(json['monthlyAmount']),
      totalMonths: serializer.fromJson<int>(json['totalMonths']),
      payoutTurn: serializer.fromJson<int>(json['payoutTurn']),
      startDate: serializer.fromJson<DateTime>(json['startDate']),
      payoutAmount: serializer.fromJson<double>(json['payoutAmount']),
      payoutTransactionId: serializer.fromJson<int?>(
        json['payoutTransactionId'],
      ),
      cancelledAt: serializer.fromJson<DateTime?>(json['cancelledAt']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'name': serializer.toJson<String>(name),
      'monthlyAmount': serializer.toJson<double>(monthlyAmount),
      'totalMonths': serializer.toJson<int>(totalMonths),
      'payoutTurn': serializer.toJson<int>(payoutTurn),
      'startDate': serializer.toJson<DateTime>(startDate),
      'payoutAmount': serializer.toJson<double>(payoutAmount),
      'payoutTransactionId': serializer.toJson<int?>(payoutTransactionId),
      'cancelledAt': serializer.toJson<DateTime?>(cancelledAt),
      'createdAt': serializer.toJson<DateTime>(createdAt),
    };
  }

  GamaeyaData copyWith({
    int? id,
    String? name,
    double? monthlyAmount,
    int? totalMonths,
    int? payoutTurn,
    DateTime? startDate,
    double? payoutAmount,
    Value<int?> payoutTransactionId = const Value.absent(),
    Value<DateTime?> cancelledAt = const Value.absent(),
    DateTime? createdAt,
  }) => GamaeyaData(
    id: id ?? this.id,
    name: name ?? this.name,
    monthlyAmount: monthlyAmount ?? this.monthlyAmount,
    totalMonths: totalMonths ?? this.totalMonths,
    payoutTurn: payoutTurn ?? this.payoutTurn,
    startDate: startDate ?? this.startDate,
    payoutAmount: payoutAmount ?? this.payoutAmount,
    payoutTransactionId: payoutTransactionId.present
        ? payoutTransactionId.value
        : this.payoutTransactionId,
    cancelledAt: cancelledAt.present ? cancelledAt.value : this.cancelledAt,
    createdAt: createdAt ?? this.createdAt,
  );
  GamaeyaData copyWithCompanion(GamaeyasCompanion data) {
    return GamaeyaData(
      id: data.id.present ? data.id.value : this.id,
      name: data.name.present ? data.name.value : this.name,
      monthlyAmount: data.monthlyAmount.present
          ? data.monthlyAmount.value
          : this.monthlyAmount,
      totalMonths: data.totalMonths.present
          ? data.totalMonths.value
          : this.totalMonths,
      payoutTurn: data.payoutTurn.present
          ? data.payoutTurn.value
          : this.payoutTurn,
      startDate: data.startDate.present ? data.startDate.value : this.startDate,
      payoutAmount: data.payoutAmount.present
          ? data.payoutAmount.value
          : this.payoutAmount,
      payoutTransactionId: data.payoutTransactionId.present
          ? data.payoutTransactionId.value
          : this.payoutTransactionId,
      cancelledAt: data.cancelledAt.present
          ? data.cancelledAt.value
          : this.cancelledAt,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('GamaeyaData(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('monthlyAmount: $monthlyAmount, ')
          ..write('totalMonths: $totalMonths, ')
          ..write('payoutTurn: $payoutTurn, ')
          ..write('startDate: $startDate, ')
          ..write('payoutAmount: $payoutAmount, ')
          ..write('payoutTransactionId: $payoutTransactionId, ')
          ..write('cancelledAt: $cancelledAt, ')
          ..write('createdAt: $createdAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    name,
    monthlyAmount,
    totalMonths,
    payoutTurn,
    startDate,
    payoutAmount,
    payoutTransactionId,
    cancelledAt,
    createdAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is GamaeyaData &&
          other.id == this.id &&
          other.name == this.name &&
          other.monthlyAmount == this.monthlyAmount &&
          other.totalMonths == this.totalMonths &&
          other.payoutTurn == this.payoutTurn &&
          other.startDate == this.startDate &&
          other.payoutAmount == this.payoutAmount &&
          other.payoutTransactionId == this.payoutTransactionId &&
          other.cancelledAt == this.cancelledAt &&
          other.createdAt == this.createdAt);
}

class GamaeyasCompanion extends UpdateCompanion<GamaeyaData> {
  final Value<int> id;
  final Value<String> name;
  final Value<double> monthlyAmount;
  final Value<int> totalMonths;
  final Value<int> payoutTurn;
  final Value<DateTime> startDate;
  final Value<double> payoutAmount;
  final Value<int?> payoutTransactionId;
  final Value<DateTime?> cancelledAt;
  final Value<DateTime> createdAt;
  const GamaeyasCompanion({
    this.id = const Value.absent(),
    this.name = const Value.absent(),
    this.monthlyAmount = const Value.absent(),
    this.totalMonths = const Value.absent(),
    this.payoutTurn = const Value.absent(),
    this.startDate = const Value.absent(),
    this.payoutAmount = const Value.absent(),
    this.payoutTransactionId = const Value.absent(),
    this.cancelledAt = const Value.absent(),
    this.createdAt = const Value.absent(),
  });
  GamaeyasCompanion.insert({
    this.id = const Value.absent(),
    required String name,
    required double monthlyAmount,
    required int totalMonths,
    required int payoutTurn,
    required DateTime startDate,
    required double payoutAmount,
    this.payoutTransactionId = const Value.absent(),
    this.cancelledAt = const Value.absent(),
    this.createdAt = const Value.absent(),
  }) : name = Value(name),
       monthlyAmount = Value(monthlyAmount),
       totalMonths = Value(totalMonths),
       payoutTurn = Value(payoutTurn),
       startDate = Value(startDate),
       payoutAmount = Value(payoutAmount);
  static Insertable<GamaeyaData> custom({
    Expression<int>? id,
    Expression<String>? name,
    Expression<double>? monthlyAmount,
    Expression<int>? totalMonths,
    Expression<int>? payoutTurn,
    Expression<DateTime>? startDate,
    Expression<double>? payoutAmount,
    Expression<int>? payoutTransactionId,
    Expression<DateTime>? cancelledAt,
    Expression<DateTime>? createdAt,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (name != null) 'name': name,
      if (monthlyAmount != null) 'monthly_amount': monthlyAmount,
      if (totalMonths != null) 'total_months': totalMonths,
      if (payoutTurn != null) 'payout_turn': payoutTurn,
      if (startDate != null) 'start_date': startDate,
      if (payoutAmount != null) 'payout_amount': payoutAmount,
      if (payoutTransactionId != null)
        'payout_transaction_id': payoutTransactionId,
      if (cancelledAt != null) 'cancelled_at': cancelledAt,
      if (createdAt != null) 'created_at': createdAt,
    });
  }

  GamaeyasCompanion copyWith({
    Value<int>? id,
    Value<String>? name,
    Value<double>? monthlyAmount,
    Value<int>? totalMonths,
    Value<int>? payoutTurn,
    Value<DateTime>? startDate,
    Value<double>? payoutAmount,
    Value<int?>? payoutTransactionId,
    Value<DateTime?>? cancelledAt,
    Value<DateTime>? createdAt,
  }) {
    return GamaeyasCompanion(
      id: id ?? this.id,
      name: name ?? this.name,
      monthlyAmount: monthlyAmount ?? this.monthlyAmount,
      totalMonths: totalMonths ?? this.totalMonths,
      payoutTurn: payoutTurn ?? this.payoutTurn,
      startDate: startDate ?? this.startDate,
      payoutAmount: payoutAmount ?? this.payoutAmount,
      payoutTransactionId: payoutTransactionId ?? this.payoutTransactionId,
      cancelledAt: cancelledAt ?? this.cancelledAt,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (name.present) {
      map['name'] = Variable<String>(name.value);
    }
    if (monthlyAmount.present) {
      map['monthly_amount'] = Variable<double>(monthlyAmount.value);
    }
    if (totalMonths.present) {
      map['total_months'] = Variable<int>(totalMonths.value);
    }
    if (payoutTurn.present) {
      map['payout_turn'] = Variable<int>(payoutTurn.value);
    }
    if (startDate.present) {
      map['start_date'] = Variable<DateTime>(startDate.value);
    }
    if (payoutAmount.present) {
      map['payout_amount'] = Variable<double>(payoutAmount.value);
    }
    if (payoutTransactionId.present) {
      map['payout_transaction_id'] = Variable<int>(payoutTransactionId.value);
    }
    if (cancelledAt.present) {
      map['cancelled_at'] = Variable<DateTime>(cancelledAt.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<DateTime>(createdAt.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('GamaeyasCompanion(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('monthlyAmount: $monthlyAmount, ')
          ..write('totalMonths: $totalMonths, ')
          ..write('payoutTurn: $payoutTurn, ')
          ..write('startDate: $startDate, ')
          ..write('payoutAmount: $payoutAmount, ')
          ..write('payoutTransactionId: $payoutTransactionId, ')
          ..write('cancelledAt: $cancelledAt, ')
          ..write('createdAt: $createdAt')
          ..write(')'))
        .toString();
  }
}

class $GamaeyaPaymentsTable extends GamaeyaPayments
    with TableInfo<$GamaeyaPaymentsTable, GamaeyaPaymentData> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $GamaeyaPaymentsTable(this.attachedDatabase, [this._alias]);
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
  static const VerificationMeta _gamaeyaIdMeta = const VerificationMeta(
    'gamaeyaId',
  );
  @override
  late final GeneratedColumn<int> gamaeyaId = GeneratedColumn<int>(
    'gamaeya_id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES gamaeyas (id)',
    ),
  );
  static const VerificationMeta _monthNumberMeta = const VerificationMeta(
    'monthNumber',
  );
  @override
  late final GeneratedColumn<int> monthNumber = GeneratedColumn<int>(
    'month_number',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _transactionIdMeta = const VerificationMeta(
    'transactionId',
  );
  @override
  late final GeneratedColumn<int> transactionId = GeneratedColumn<int>(
    'transaction_id',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES transactions (id)',
    ),
  );
  static const VerificationMeta _paidAtMeta = const VerificationMeta('paidAt');
  @override
  late final GeneratedColumn<DateTime> paidAt = GeneratedColumn<DateTime>(
    'paid_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    gamaeyaId,
    monthNumber,
    transactionId,
    paidAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'gamaeya_payments';
  @override
  VerificationContext validateIntegrity(
    Insertable<GamaeyaPaymentData> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('gamaeya_id')) {
      context.handle(
        _gamaeyaIdMeta,
        gamaeyaId.isAcceptableOrUnknown(data['gamaeya_id']!, _gamaeyaIdMeta),
      );
    } else if (isInserting) {
      context.missing(_gamaeyaIdMeta);
    }
    if (data.containsKey('month_number')) {
      context.handle(
        _monthNumberMeta,
        monthNumber.isAcceptableOrUnknown(
          data['month_number']!,
          _monthNumberMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_monthNumberMeta);
    }
    if (data.containsKey('transaction_id')) {
      context.handle(
        _transactionIdMeta,
        transactionId.isAcceptableOrUnknown(
          data['transaction_id']!,
          _transactionIdMeta,
        ),
      );
    }
    if (data.containsKey('paid_at')) {
      context.handle(
        _paidAtMeta,
        paidAt.isAcceptableOrUnknown(data['paid_at']!, _paidAtMeta),
      );
    } else if (isInserting) {
      context.missing(_paidAtMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  List<Set<GeneratedColumn>> get uniqueKeys => [
    {gamaeyaId, monthNumber},
  ];
  @override
  GamaeyaPaymentData map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return GamaeyaPaymentData(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      gamaeyaId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}gamaeya_id'],
      )!,
      monthNumber: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}month_number'],
      )!,
      transactionId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}transaction_id'],
      ),
      paidAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}paid_at'],
      )!,
    );
  }

  @override
  $GamaeyaPaymentsTable createAlias(String alias) {
    return $GamaeyaPaymentsTable(attachedDatabase, alias);
  }
}

class GamaeyaPaymentData extends DataClass
    implements Insertable<GamaeyaPaymentData> {
  final int id;
  final int gamaeyaId;
  final int monthNumber;
  final int? transactionId;
  final DateTime paidAt;
  const GamaeyaPaymentData({
    required this.id,
    required this.gamaeyaId,
    required this.monthNumber,
    this.transactionId,
    required this.paidAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['gamaeya_id'] = Variable<int>(gamaeyaId);
    map['month_number'] = Variable<int>(monthNumber);
    if (!nullToAbsent || transactionId != null) {
      map['transaction_id'] = Variable<int>(transactionId);
    }
    map['paid_at'] = Variable<DateTime>(paidAt);
    return map;
  }

  GamaeyaPaymentsCompanion toCompanion(bool nullToAbsent) {
    return GamaeyaPaymentsCompanion(
      id: Value(id),
      gamaeyaId: Value(gamaeyaId),
      monthNumber: Value(monthNumber),
      transactionId: transactionId == null && nullToAbsent
          ? const Value.absent()
          : Value(transactionId),
      paidAt: Value(paidAt),
    );
  }

  factory GamaeyaPaymentData.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return GamaeyaPaymentData(
      id: serializer.fromJson<int>(json['id']),
      gamaeyaId: serializer.fromJson<int>(json['gamaeyaId']),
      monthNumber: serializer.fromJson<int>(json['monthNumber']),
      transactionId: serializer.fromJson<int?>(json['transactionId']),
      paidAt: serializer.fromJson<DateTime>(json['paidAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'gamaeyaId': serializer.toJson<int>(gamaeyaId),
      'monthNumber': serializer.toJson<int>(monthNumber),
      'transactionId': serializer.toJson<int?>(transactionId),
      'paidAt': serializer.toJson<DateTime>(paidAt),
    };
  }

  GamaeyaPaymentData copyWith({
    int? id,
    int? gamaeyaId,
    int? monthNumber,
    Value<int?> transactionId = const Value.absent(),
    DateTime? paidAt,
  }) => GamaeyaPaymentData(
    id: id ?? this.id,
    gamaeyaId: gamaeyaId ?? this.gamaeyaId,
    monthNumber: monthNumber ?? this.monthNumber,
    transactionId: transactionId.present
        ? transactionId.value
        : this.transactionId,
    paidAt: paidAt ?? this.paidAt,
  );
  GamaeyaPaymentData copyWithCompanion(GamaeyaPaymentsCompanion data) {
    return GamaeyaPaymentData(
      id: data.id.present ? data.id.value : this.id,
      gamaeyaId: data.gamaeyaId.present ? data.gamaeyaId.value : this.gamaeyaId,
      monthNumber: data.monthNumber.present
          ? data.monthNumber.value
          : this.monthNumber,
      transactionId: data.transactionId.present
          ? data.transactionId.value
          : this.transactionId,
      paidAt: data.paidAt.present ? data.paidAt.value : this.paidAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('GamaeyaPaymentData(')
          ..write('id: $id, ')
          ..write('gamaeyaId: $gamaeyaId, ')
          ..write('monthNumber: $monthNumber, ')
          ..write('transactionId: $transactionId, ')
          ..write('paidAt: $paidAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode =>
      Object.hash(id, gamaeyaId, monthNumber, transactionId, paidAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is GamaeyaPaymentData &&
          other.id == this.id &&
          other.gamaeyaId == this.gamaeyaId &&
          other.monthNumber == this.monthNumber &&
          other.transactionId == this.transactionId &&
          other.paidAt == this.paidAt);
}

class GamaeyaPaymentsCompanion extends UpdateCompanion<GamaeyaPaymentData> {
  final Value<int> id;
  final Value<int> gamaeyaId;
  final Value<int> monthNumber;
  final Value<int?> transactionId;
  final Value<DateTime> paidAt;
  const GamaeyaPaymentsCompanion({
    this.id = const Value.absent(),
    this.gamaeyaId = const Value.absent(),
    this.monthNumber = const Value.absent(),
    this.transactionId = const Value.absent(),
    this.paidAt = const Value.absent(),
  });
  GamaeyaPaymentsCompanion.insert({
    this.id = const Value.absent(),
    required int gamaeyaId,
    required int monthNumber,
    this.transactionId = const Value.absent(),
    required DateTime paidAt,
  }) : gamaeyaId = Value(gamaeyaId),
       monthNumber = Value(monthNumber),
       paidAt = Value(paidAt);
  static Insertable<GamaeyaPaymentData> custom({
    Expression<int>? id,
    Expression<int>? gamaeyaId,
    Expression<int>? monthNumber,
    Expression<int>? transactionId,
    Expression<DateTime>? paidAt,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (gamaeyaId != null) 'gamaeya_id': gamaeyaId,
      if (monthNumber != null) 'month_number': monthNumber,
      if (transactionId != null) 'transaction_id': transactionId,
      if (paidAt != null) 'paid_at': paidAt,
    });
  }

  GamaeyaPaymentsCompanion copyWith({
    Value<int>? id,
    Value<int>? gamaeyaId,
    Value<int>? monthNumber,
    Value<int?>? transactionId,
    Value<DateTime>? paidAt,
  }) {
    return GamaeyaPaymentsCompanion(
      id: id ?? this.id,
      gamaeyaId: gamaeyaId ?? this.gamaeyaId,
      monthNumber: monthNumber ?? this.monthNumber,
      transactionId: transactionId ?? this.transactionId,
      paidAt: paidAt ?? this.paidAt,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (gamaeyaId.present) {
      map['gamaeya_id'] = Variable<int>(gamaeyaId.value);
    }
    if (monthNumber.present) {
      map['month_number'] = Variable<int>(monthNumber.value);
    }
    if (transactionId.present) {
      map['transaction_id'] = Variable<int>(transactionId.value);
    }
    if (paidAt.present) {
      map['paid_at'] = Variable<DateTime>(paidAt.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('GamaeyaPaymentsCompanion(')
          ..write('id: $id, ')
          ..write('gamaeyaId: $gamaeyaId, ')
          ..write('monthNumber: $monthNumber, ')
          ..write('transactionId: $transactionId, ')
          ..write('paidAt: $paidAt')
          ..write(')'))
        .toString();
  }
}

class $GamaeyaRefundsTable extends GamaeyaRefunds
    with TableInfo<$GamaeyaRefundsTable, GamaeyaRefundData> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $GamaeyaRefundsTable(this.attachedDatabase, [this._alias]);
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
  static const VerificationMeta _gamaeyaIdMeta = const VerificationMeta(
    'gamaeyaId',
  );
  @override
  late final GeneratedColumn<int> gamaeyaId = GeneratedColumn<int>(
    'gamaeya_id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES gamaeyas (id)',
    ),
  );
  static const VerificationMeta _amountMeta = const VerificationMeta('amount');
  @override
  late final GeneratedColumn<int> amount = GeneratedColumn<int>(
    'amount',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _transactionIdMeta = const VerificationMeta(
    'transactionId',
  );
  @override
  late final GeneratedColumn<int> transactionId = GeneratedColumn<int>(
    'transaction_id',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES transactions (id)',
    ),
  );
  static const VerificationMeta _refundedAtMeta = const VerificationMeta(
    'refundedAt',
  );
  @override
  late final GeneratedColumn<DateTime> refundedAt = GeneratedColumn<DateTime>(
    'refunded_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    gamaeyaId,
    amount,
    transactionId,
    refundedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'gamaeya_refunds';
  @override
  VerificationContext validateIntegrity(
    Insertable<GamaeyaRefundData> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('gamaeya_id')) {
      context.handle(
        _gamaeyaIdMeta,
        gamaeyaId.isAcceptableOrUnknown(data['gamaeya_id']!, _gamaeyaIdMeta),
      );
    } else if (isInserting) {
      context.missing(_gamaeyaIdMeta);
    }
    if (data.containsKey('amount')) {
      context.handle(
        _amountMeta,
        amount.isAcceptableOrUnknown(data['amount']!, _amountMeta),
      );
    } else if (isInserting) {
      context.missing(_amountMeta);
    }
    if (data.containsKey('transaction_id')) {
      context.handle(
        _transactionIdMeta,
        transactionId.isAcceptableOrUnknown(
          data['transaction_id']!,
          _transactionIdMeta,
        ),
      );
    }
    if (data.containsKey('refunded_at')) {
      context.handle(
        _refundedAtMeta,
        refundedAt.isAcceptableOrUnknown(data['refunded_at']!, _refundedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_refundedAtMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  GamaeyaRefundData map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return GamaeyaRefundData(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      gamaeyaId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}gamaeya_id'],
      )!,
      amount: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}amount'],
      )!,
      transactionId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}transaction_id'],
      ),
      refundedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}refunded_at'],
      )!,
    );
  }

  @override
  $GamaeyaRefundsTable createAlias(String alias) {
    return $GamaeyaRefundsTable(attachedDatabase, alias);
  }
}

class GamaeyaRefundData extends DataClass
    implements Insertable<GamaeyaRefundData> {
  final int id;
  final int gamaeyaId;
  final int amount;
  final int? transactionId;
  final DateTime refundedAt;
  const GamaeyaRefundData({
    required this.id,
    required this.gamaeyaId,
    required this.amount,
    this.transactionId,
    required this.refundedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['gamaeya_id'] = Variable<int>(gamaeyaId);
    map['amount'] = Variable<int>(amount);
    if (!nullToAbsent || transactionId != null) {
      map['transaction_id'] = Variable<int>(transactionId);
    }
    map['refunded_at'] = Variable<DateTime>(refundedAt);
    return map;
  }

  GamaeyaRefundsCompanion toCompanion(bool nullToAbsent) {
    return GamaeyaRefundsCompanion(
      id: Value(id),
      gamaeyaId: Value(gamaeyaId),
      amount: Value(amount),
      transactionId: transactionId == null && nullToAbsent
          ? const Value.absent()
          : Value(transactionId),
      refundedAt: Value(refundedAt),
    );
  }

  factory GamaeyaRefundData.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return GamaeyaRefundData(
      id: serializer.fromJson<int>(json['id']),
      gamaeyaId: serializer.fromJson<int>(json['gamaeyaId']),
      amount: serializer.fromJson<int>(json['amount']),
      transactionId: serializer.fromJson<int?>(json['transactionId']),
      refundedAt: serializer.fromJson<DateTime>(json['refundedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'gamaeyaId': serializer.toJson<int>(gamaeyaId),
      'amount': serializer.toJson<int>(amount),
      'transactionId': serializer.toJson<int?>(transactionId),
      'refundedAt': serializer.toJson<DateTime>(refundedAt),
    };
  }

  GamaeyaRefundData copyWith({
    int? id,
    int? gamaeyaId,
    int? amount,
    Value<int?> transactionId = const Value.absent(),
    DateTime? refundedAt,
  }) => GamaeyaRefundData(
    id: id ?? this.id,
    gamaeyaId: gamaeyaId ?? this.gamaeyaId,
    amount: amount ?? this.amount,
    transactionId: transactionId.present
        ? transactionId.value
        : this.transactionId,
    refundedAt: refundedAt ?? this.refundedAt,
  );
  GamaeyaRefundData copyWithCompanion(GamaeyaRefundsCompanion data) {
    return GamaeyaRefundData(
      id: data.id.present ? data.id.value : this.id,
      gamaeyaId: data.gamaeyaId.present ? data.gamaeyaId.value : this.gamaeyaId,
      amount: data.amount.present ? data.amount.value : this.amount,
      transactionId: data.transactionId.present
          ? data.transactionId.value
          : this.transactionId,
      refundedAt: data.refundedAt.present
          ? data.refundedAt.value
          : this.refundedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('GamaeyaRefundData(')
          ..write('id: $id, ')
          ..write('gamaeyaId: $gamaeyaId, ')
          ..write('amount: $amount, ')
          ..write('transactionId: $transactionId, ')
          ..write('refundedAt: $refundedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode =>
      Object.hash(id, gamaeyaId, amount, transactionId, refundedAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is GamaeyaRefundData &&
          other.id == this.id &&
          other.gamaeyaId == this.gamaeyaId &&
          other.amount == this.amount &&
          other.transactionId == this.transactionId &&
          other.refundedAt == this.refundedAt);
}

class GamaeyaRefundsCompanion extends UpdateCompanion<GamaeyaRefundData> {
  final Value<int> id;
  final Value<int> gamaeyaId;
  final Value<int> amount;
  final Value<int?> transactionId;
  final Value<DateTime> refundedAt;
  const GamaeyaRefundsCompanion({
    this.id = const Value.absent(),
    this.gamaeyaId = const Value.absent(),
    this.amount = const Value.absent(),
    this.transactionId = const Value.absent(),
    this.refundedAt = const Value.absent(),
  });
  GamaeyaRefundsCompanion.insert({
    this.id = const Value.absent(),
    required int gamaeyaId,
    required int amount,
    this.transactionId = const Value.absent(),
    required DateTime refundedAt,
  }) : gamaeyaId = Value(gamaeyaId),
       amount = Value(amount),
       refundedAt = Value(refundedAt);
  static Insertable<GamaeyaRefundData> custom({
    Expression<int>? id,
    Expression<int>? gamaeyaId,
    Expression<int>? amount,
    Expression<int>? transactionId,
    Expression<DateTime>? refundedAt,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (gamaeyaId != null) 'gamaeya_id': gamaeyaId,
      if (amount != null) 'amount': amount,
      if (transactionId != null) 'transaction_id': transactionId,
      if (refundedAt != null) 'refunded_at': refundedAt,
    });
  }

  GamaeyaRefundsCompanion copyWith({
    Value<int>? id,
    Value<int>? gamaeyaId,
    Value<int>? amount,
    Value<int?>? transactionId,
    Value<DateTime>? refundedAt,
  }) {
    return GamaeyaRefundsCompanion(
      id: id ?? this.id,
      gamaeyaId: gamaeyaId ?? this.gamaeyaId,
      amount: amount ?? this.amount,
      transactionId: transactionId ?? this.transactionId,
      refundedAt: refundedAt ?? this.refundedAt,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (gamaeyaId.present) {
      map['gamaeya_id'] = Variable<int>(gamaeyaId.value);
    }
    if (amount.present) {
      map['amount'] = Variable<int>(amount.value);
    }
    if (transactionId.present) {
      map['transaction_id'] = Variable<int>(transactionId.value);
    }
    if (refundedAt.present) {
      map['refunded_at'] = Variable<DateTime>(refundedAt.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('GamaeyaRefundsCompanion(')
          ..write('id: $id, ')
          ..write('gamaeyaId: $gamaeyaId, ')
          ..write('amount: $amount, ')
          ..write('transactionId: $transactionId, ')
          ..write('refundedAt: $refundedAt')
          ..write(')'))
        .toString();
  }
}

abstract class _$AppDatabase extends GeneratedDatabase {
  _$AppDatabase(QueryExecutor e) : super(e);
  $AppDatabaseManager get managers => $AppDatabaseManager(this);
  late final $CategoriesTable categories = $CategoriesTable(this);
  late final $TransactionsTable transactions = $TransactionsTable(this);
  late final $UserRulesTable userRules = $UserRulesTable(this);
  late final $MonthBudgetsTable monthBudgets = $MonthBudgetsTable(this);
  late final $GoalsTable goals = $GoalsTable(this);
  late final $GoalSavingsTable goalSavings = $GoalSavingsTable(this);
  late final $RemindersTable reminders = $RemindersTable(this);
  late final $DebtsTable debts = $DebtsTable(this);
  late final $DebtPaymentsTable debtPayments = $DebtPaymentsTable(this);
  late final $ExpectedIncomePlansTable expectedIncomePlans =
      $ExpectedIncomePlansTable(this);
  late final $ExpectedIncomeReceiptsTable expectedIncomeReceipts =
      $ExpectedIncomeReceiptsTable(this);
  late final $ExpectedIncomeReceiptPartsTable expectedIncomeReceiptParts =
      $ExpectedIncomeReceiptPartsTable(this);
  late final $GamaeyasTable gamaeyas = $GamaeyasTable(this);
  late final $GamaeyaPaymentsTable gamaeyaPayments = $GamaeyaPaymentsTable(
    this,
  );
  late final $GamaeyaRefundsTable gamaeyaRefunds = $GamaeyaRefundsTable(this);
  late final Index idxTransactionsCreatedAt = Index(
    'idx_transactions_created_at',
    'CREATE INDEX idx_transactions_created_at ON transactions (created_at)',
  );
  late final Index idxTransactionsCategoryCreated = Index(
    'idx_transactions_category_created',
    'CREATE INDEX idx_transactions_category_created ON transactions (category_id, created_at)',
  );
  late final Index idxTransactionsKindCreated = Index(
    'idx_transactions_kind_created',
    'CREATE INDEX idx_transactions_kind_created ON transactions (kind, created_at)',
  );
  late final Index idxGoalSavingsGoalId = Index(
    'idx_goal_savings_goal_id',
    'CREATE INDEX idx_goal_savings_goal_id ON goal_savings (goal_id)',
  );
  late final Index idxGoalSavingsSavedAt = Index(
    'idx_goal_savings_saved_at',
    'CREATE INDEX idx_goal_savings_saved_at ON goal_savings (saved_at)',
  );
  late final Index idxExpectedIncomeReceiptsPlanId = Index(
    'idx_expected_income_receipts_plan_id',
    'CREATE INDEX idx_expected_income_receipts_plan_id ON expected_income_receipts (plan_id)',
  );
  late final Index idxExpectedIncomeReceiptsDueDate = Index(
    'idx_expected_income_receipts_due_date',
    'CREATE INDEX idx_expected_income_receipts_due_date ON expected_income_receipts (due_date)',
  );
  late final Index idxExpectedIncomeReceiptPartsReceiptId = Index(
    'idx_expected_income_receipt_parts_receipt_id',
    'CREATE INDEX idx_expected_income_receipt_parts_receipt_id ON expected_income_receipt_parts (receipt_id)',
  );
  late final Index idxGamaeyaRefundsGamaeyaId = Index(
    'idx_gamaeya_refunds_gamaeya_id',
    'CREATE INDEX idx_gamaeya_refunds_gamaeya_id ON gamaeya_refunds (gamaeya_id)',
  );
  @override
  Iterable<TableInfo<Table, Object?>> get allTables =>
      allSchemaEntities.whereType<TableInfo<Table, Object?>>();
  @override
  List<DatabaseSchemaEntity> get allSchemaEntities => [
    categories,
    transactions,
    userRules,
    monthBudgets,
    goals,
    goalSavings,
    reminders,
    debts,
    debtPayments,
    expectedIncomePlans,
    expectedIncomeReceipts,
    expectedIncomeReceiptParts,
    gamaeyas,
    gamaeyaPayments,
    gamaeyaRefunds,
    idxTransactionsCreatedAt,
    idxTransactionsCategoryCreated,
    idxTransactionsKindCreated,
    idxGoalSavingsGoalId,
    idxGoalSavingsSavedAt,
    idxExpectedIncomeReceiptsPlanId,
    idxExpectedIncomeReceiptsDueDate,
    idxExpectedIncomeReceiptPartsReceiptId,
    idxGamaeyaRefundsGamaeyaId,
  ];
}

typedef $$CategoriesTableCreateCompanionBuilder =
    CategoriesCompanion Function({
      Value<int> id,
      required String name,
      required String icon,
      required String colorHex,
      Value<bool> isDefault,
      Value<bool> isArchived,
      Value<int> sortOrder,
      Value<bool> createdByAi,
      Value<DateTime> createdAt,
    });
typedef $$CategoriesTableUpdateCompanionBuilder =
    CategoriesCompanion Function({
      Value<int> id,
      Value<String> name,
      Value<String> icon,
      Value<String> colorHex,
      Value<bool> isDefault,
      Value<bool> isArchived,
      Value<int> sortOrder,
      Value<bool> createdByAi,
      Value<DateTime> createdAt,
    });

final class $$CategoriesTableReferences
    extends BaseReferences<_$AppDatabase, $CategoriesTable, CategoryData> {
  $$CategoriesTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static MultiTypedResultKey<$TransactionsTable, List<TransactionData>>
  _transactionsRefsTable(_$AppDatabase db) => MultiTypedResultKey.fromTable(
    db.transactions,
    aliasName: 'categories__id__transactions__category_id',
  );

  $$TransactionsTableProcessedTableManager get transactionsRefs {
    final manager = $$TransactionsTableTableManager(
      $_db,
      $_db.transactions,
    ).filter((f) => f.categoryId.id.sqlEquals($_itemColumn<int>('id')!));

    final cache = $_typedResult.readTableOrNull(_transactionsRefsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }

  static MultiTypedResultKey<$UserRulesTable, List<UserRuleData>>
  _userRulesRefsTable(_$AppDatabase db) => MultiTypedResultKey.fromTable(
    db.userRules,
    aliasName: 'categories__id__user_rules__category_id',
  );

  $$UserRulesTableProcessedTableManager get userRulesRefs {
    final manager = $$UserRulesTableTableManager(
      $_db,
      $_db.userRules,
    ).filter((f) => f.categoryId.id.sqlEquals($_itemColumn<int>('id')!));

    final cache = $_typedResult.readTableOrNull(_userRulesRefsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }
}

class $$CategoriesTableFilterComposer
    extends Composer<_$AppDatabase, $CategoriesTable> {
  $$CategoriesTableFilterComposer({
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

  ColumnFilters<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get icon => $composableBuilder(
    column: $table.icon,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get colorHex => $composableBuilder(
    column: $table.colorHex,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get isDefault => $composableBuilder(
    column: $table.isDefault,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get isArchived => $composableBuilder(
    column: $table.isArchived,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get sortOrder => $composableBuilder(
    column: $table.sortOrder,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get createdByAi => $composableBuilder(
    column: $table.createdByAi,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnFilters(column),
  );

  Expression<bool> transactionsRefs(
    Expression<bool> Function($$TransactionsTableFilterComposer f) f,
  ) {
    final $$TransactionsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.transactions,
      getReferencedColumn: (t) => t.categoryId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$TransactionsTableFilterComposer(
            $db: $db,
            $table: $db.transactions,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<bool> userRulesRefs(
    Expression<bool> Function($$UserRulesTableFilterComposer f) f,
  ) {
    final $$UserRulesTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.userRules,
      getReferencedColumn: (t) => t.categoryId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$UserRulesTableFilterComposer(
            $db: $db,
            $table: $db.userRules,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$CategoriesTableOrderingComposer
    extends Composer<_$AppDatabase, $CategoriesTable> {
  $$CategoriesTableOrderingComposer({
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

  ColumnOrderings<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get icon => $composableBuilder(
    column: $table.icon,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get colorHex => $composableBuilder(
    column: $table.colorHex,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get isDefault => $composableBuilder(
    column: $table.isDefault,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get isArchived => $composableBuilder(
    column: $table.isArchived,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get sortOrder => $composableBuilder(
    column: $table.sortOrder,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get createdByAi => $composableBuilder(
    column: $table.createdByAi,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$CategoriesTableAnnotationComposer
    extends Composer<_$AppDatabase, $CategoriesTable> {
  $$CategoriesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get name =>
      $composableBuilder(column: $table.name, builder: (column) => column);

  GeneratedColumn<String> get icon =>
      $composableBuilder(column: $table.icon, builder: (column) => column);

  GeneratedColumn<String> get colorHex =>
      $composableBuilder(column: $table.colorHex, builder: (column) => column);

  GeneratedColumn<bool> get isDefault =>
      $composableBuilder(column: $table.isDefault, builder: (column) => column);

  GeneratedColumn<bool> get isArchived => $composableBuilder(
    column: $table.isArchived,
    builder: (column) => column,
  );

  GeneratedColumn<int> get sortOrder =>
      $composableBuilder(column: $table.sortOrder, builder: (column) => column);

  GeneratedColumn<bool> get createdByAi => $composableBuilder(
    column: $table.createdByAi,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  Expression<T> transactionsRefs<T extends Object>(
    Expression<T> Function($$TransactionsTableAnnotationComposer a) f,
  ) {
    final $$TransactionsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.transactions,
      getReferencedColumn: (t) => t.categoryId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$TransactionsTableAnnotationComposer(
            $db: $db,
            $table: $db.transactions,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<T> userRulesRefs<T extends Object>(
    Expression<T> Function($$UserRulesTableAnnotationComposer a) f,
  ) {
    final $$UserRulesTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.userRules,
      getReferencedColumn: (t) => t.categoryId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$UserRulesTableAnnotationComposer(
            $db: $db,
            $table: $db.userRules,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$CategoriesTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $CategoriesTable,
          CategoryData,
          $$CategoriesTableFilterComposer,
          $$CategoriesTableOrderingComposer,
          $$CategoriesTableAnnotationComposer,
          $$CategoriesTableCreateCompanionBuilder,
          $$CategoriesTableUpdateCompanionBuilder,
          (CategoryData, $$CategoriesTableReferences),
          CategoryData,
          PrefetchHooks Function({bool transactionsRefs, bool userRulesRefs})
        > {
  $$CategoriesTableTableManager(_$AppDatabase db, $CategoriesTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$CategoriesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$CategoriesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$CategoriesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<String> name = const Value.absent(),
                Value<String> icon = const Value.absent(),
                Value<String> colorHex = const Value.absent(),
                Value<bool> isDefault = const Value.absent(),
                Value<bool> isArchived = const Value.absent(),
                Value<int> sortOrder = const Value.absent(),
                Value<bool> createdByAi = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
              }) => CategoriesCompanion(
                id: id,
                name: name,
                icon: icon,
                colorHex: colorHex,
                isDefault: isDefault,
                isArchived: isArchived,
                sortOrder: sortOrder,
                createdByAi: createdByAi,
                createdAt: createdAt,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required String name,
                required String icon,
                required String colorHex,
                Value<bool> isDefault = const Value.absent(),
                Value<bool> isArchived = const Value.absent(),
                Value<int> sortOrder = const Value.absent(),
                Value<bool> createdByAi = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
              }) => CategoriesCompanion.insert(
                id: id,
                name: name,
                icon: icon,
                colorHex: colorHex,
                isDefault: isDefault,
                isArchived: isArchived,
                sortOrder: sortOrder,
                createdByAi: createdByAi,
                createdAt: createdAt,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$CategoriesTable, CategoryData>(table),
                  $$CategoriesTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback:
              ({transactionsRefs = false, userRulesRefs = false}) {
                return PrefetchHooks(
                  db: db,
                  explicitlyWatchedTables: [
                    if (transactionsRefs) db.transactions,
                    if (userRulesRefs) db.userRules,
                  ],
                  addJoins: null,
                  getPrefetchedDataCallback: (items) async {
                    return [
                      if (transactionsRefs)
                        await $_getPrefetchedDataByColumns<
                          CategoryData,
                          $CategoriesTable,
                          TransactionData,
                          $TransactionsTable
                        >(
                          currentTable: table,
                          referencedTable: $$CategoriesTableReferences
                              ._transactionsRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$CategoriesTableReferences(
                                db,
                                table,
                                p0,
                              ).transactionsRefs,
                          currentColumn: 'id',
                          referencedColumn: 'category_id',
                          typedResults: items,
                        ),
                      if (userRulesRefs)
                        await $_getPrefetchedDataByColumns<
                          CategoryData,
                          $CategoriesTable,
                          UserRuleData,
                          $UserRulesTable
                        >(
                          currentTable: table,
                          referencedTable: $$CategoriesTableReferences
                              ._userRulesRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$CategoriesTableReferences(
                                db,
                                table,
                                p0,
                              ).userRulesRefs,
                          currentColumn: 'id',
                          referencedColumn: 'category_id',
                          typedResults: items,
                        ),
                    ];
                  },
                );
              },
        ),
      );
}

typedef $$CategoriesTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $CategoriesTable,
      CategoryData,
      $$CategoriesTableFilterComposer,
      $$CategoriesTableOrderingComposer,
      $$CategoriesTableAnnotationComposer,
      $$CategoriesTableCreateCompanionBuilder,
      $$CategoriesTableUpdateCompanionBuilder,
      (CategoryData, $$CategoriesTableReferences),
      CategoryData,
      PrefetchHooks Function({bool transactionsRefs, bool userRulesRefs})
    >;
typedef $$TransactionsTableCreateCompanionBuilder =
    TransactionsCompanion Function({
      Value<int> id,
      required int amount,
      required String description,
      required int categoryId,
      required String kind,
      required String source,
      Value<String?> note,
      Value<double?> foreignAmount,
      Value<String?> foreignCurrency,
      required DateTime createdAt,
    });
typedef $$TransactionsTableUpdateCompanionBuilder =
    TransactionsCompanion Function({
      Value<int> id,
      Value<int> amount,
      Value<String> description,
      Value<int> categoryId,
      Value<String> kind,
      Value<String> source,
      Value<String?> note,
      Value<double?> foreignAmount,
      Value<String?> foreignCurrency,
      Value<DateTime> createdAt,
    });

final class $$TransactionsTableReferences
    extends BaseReferences<_$AppDatabase, $TransactionsTable, TransactionData> {
  $$TransactionsTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static $CategoriesTable _categoryIdTable(_$AppDatabase db) =>
      db.categories.createAlias('transactions__category_id__categories__id');

  $$CategoriesTableProcessedTableManager get categoryId {
    final $_column = $_itemColumn<int>('category_id')!;

    final manager = $$CategoriesTableTableManager(
      $_db,
      $_db.categories,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_categoryIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }

  static MultiTypedResultKey<$DebtPaymentsTable, List<DebtPaymentData>>
  _debtPaymentsRefsTable(_$AppDatabase db) => MultiTypedResultKey.fromTable(
    db.debtPayments,
    aliasName: 'transactions__id__debt_payments__transaction_id',
  );

  $$DebtPaymentsTableProcessedTableManager get debtPaymentsRefs {
    final manager = $$DebtPaymentsTableTableManager(
      $_db,
      $_db.debtPayments,
    ).filter((f) => f.transactionId.id.sqlEquals($_itemColumn<int>('id')!));

    final cache = $_typedResult.readTableOrNull(_debtPaymentsRefsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }

  static MultiTypedResultKey<
    $ExpectedIncomeReceiptsTable,
    List<ExpectedIncomeReceiptData>
  >
  _expectedIncomeReceiptsRefsTable(_$AppDatabase db) =>
      MultiTypedResultKey.fromTable(
        db.expectedIncomeReceipts,
        aliasName: 'transactions__id__expected_income_receipts__transaction_id',
      );

  $$ExpectedIncomeReceiptsTableProcessedTableManager
  get expectedIncomeReceiptsRefs {
    final manager = $$ExpectedIncomeReceiptsTableTableManager(
      $_db,
      $_db.expectedIncomeReceipts,
    ).filter((f) => f.transactionId.id.sqlEquals($_itemColumn<int>('id')!));

    final cache = $_typedResult.readTableOrNull(
      _expectedIncomeReceiptsRefsTable($_db),
    );
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }

  static MultiTypedResultKey<
    $ExpectedIncomeReceiptPartsTable,
    List<ExpectedIncomeReceiptPartData>
  >
  _expectedIncomeReceiptPartsRefsTable(_$AppDatabase db) =>
      MultiTypedResultKey.fromTable(
        db.expectedIncomeReceiptParts,
        aliasName:
            'transactions__id__expected_income_receipt_parts__transaction_id',
      );

  $$ExpectedIncomeReceiptPartsTableProcessedTableManager
  get expectedIncomeReceiptPartsRefs {
    final manager = $$ExpectedIncomeReceiptPartsTableTableManager(
      $_db,
      $_db.expectedIncomeReceiptParts,
    ).filter((f) => f.transactionId.id.sqlEquals($_itemColumn<int>('id')!));

    final cache = $_typedResult.readTableOrNull(
      _expectedIncomeReceiptPartsRefsTable($_db),
    );
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }

  static MultiTypedResultKey<$GamaeyasTable, List<GamaeyaData>>
  _gamaeyasRefsTable(_$AppDatabase db) => MultiTypedResultKey.fromTable(
    db.gamaeyas,
    aliasName: 'transactions__id__gamaeyas__payout_transaction_id',
  );

  $$GamaeyasTableProcessedTableManager get gamaeyasRefs {
    final manager = $$GamaeyasTableTableManager($_db, $_db.gamaeyas).filter(
      (f) => f.payoutTransactionId.id.sqlEquals($_itemColumn<int>('id')!),
    );

    final cache = $_typedResult.readTableOrNull(_gamaeyasRefsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }

  static MultiTypedResultKey<$GamaeyaPaymentsTable, List<GamaeyaPaymentData>>
  _gamaeyaPaymentsRefsTable(_$AppDatabase db) => MultiTypedResultKey.fromTable(
    db.gamaeyaPayments,
    aliasName: 'transactions__id__gamaeya_payments__transaction_id',
  );

  $$GamaeyaPaymentsTableProcessedTableManager get gamaeyaPaymentsRefs {
    final manager = $$GamaeyaPaymentsTableTableManager(
      $_db,
      $_db.gamaeyaPayments,
    ).filter((f) => f.transactionId.id.sqlEquals($_itemColumn<int>('id')!));

    final cache = $_typedResult.readTableOrNull(
      _gamaeyaPaymentsRefsTable($_db),
    );
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }

  static MultiTypedResultKey<$GamaeyaRefundsTable, List<GamaeyaRefundData>>
  _gamaeyaRefundsRefsTable(_$AppDatabase db) => MultiTypedResultKey.fromTable(
    db.gamaeyaRefunds,
    aliasName: 'transactions__id__gamaeya_refunds__transaction_id',
  );

  $$GamaeyaRefundsTableProcessedTableManager get gamaeyaRefundsRefs {
    final manager = $$GamaeyaRefundsTableTableManager(
      $_db,
      $_db.gamaeyaRefunds,
    ).filter((f) => f.transactionId.id.sqlEquals($_itemColumn<int>('id')!));

    final cache = $_typedResult.readTableOrNull(_gamaeyaRefundsRefsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }
}

class $$TransactionsTableFilterComposer
    extends Composer<_$AppDatabase, $TransactionsTable> {
  $$TransactionsTableFilterComposer({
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

  ColumnFilters<int> get amount => $composableBuilder(
    column: $table.amount,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get description => $composableBuilder(
    column: $table.description,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get kind => $composableBuilder(
    column: $table.kind,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get source => $composableBuilder(
    column: $table.source,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get note => $composableBuilder(
    column: $table.note,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get foreignAmount => $composableBuilder(
    column: $table.foreignAmount,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get foreignCurrency => $composableBuilder(
    column: $table.foreignCurrency,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnFilters(column),
  );

  $$CategoriesTableFilterComposer get categoryId {
    final $$CategoriesTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.categoryId,
      referencedTable: $db.categories,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$CategoriesTableFilterComposer(
            $db: $db,
            $table: $db.categories,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  Expression<bool> debtPaymentsRefs(
    Expression<bool> Function($$DebtPaymentsTableFilterComposer f) f,
  ) {
    final $$DebtPaymentsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.debtPayments,
      getReferencedColumn: (t) => t.transactionId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$DebtPaymentsTableFilterComposer(
            $db: $db,
            $table: $db.debtPayments,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<bool> expectedIncomeReceiptsRefs(
    Expression<bool> Function($$ExpectedIncomeReceiptsTableFilterComposer f) f,
  ) {
    final $$ExpectedIncomeReceiptsTableFilterComposer composer =
        $composerBuilder(
          composer: this,
          getCurrentColumn: (t) => t.id,
          referencedTable: $db.expectedIncomeReceipts,
          getReferencedColumn: (t) => t.transactionId,
          builder:
              (
                joinBuilder, {
                $addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer,
              }) => $$ExpectedIncomeReceiptsTableFilterComposer(
                $db: $db,
                $table: $db.expectedIncomeReceipts,
                $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
                joinBuilder: joinBuilder,
                $removeJoinBuilderFromRootComposer:
                    $removeJoinBuilderFromRootComposer,
              ),
        );
    return f(composer);
  }

  Expression<bool> expectedIncomeReceiptPartsRefs(
    Expression<bool> Function($$ExpectedIncomeReceiptPartsTableFilterComposer f)
    f,
  ) {
    final $$ExpectedIncomeReceiptPartsTableFilterComposer composer =
        $composerBuilder(
          composer: this,
          getCurrentColumn: (t) => t.id,
          referencedTable: $db.expectedIncomeReceiptParts,
          getReferencedColumn: (t) => t.transactionId,
          builder:
              (
                joinBuilder, {
                $addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer,
              }) => $$ExpectedIncomeReceiptPartsTableFilterComposer(
                $db: $db,
                $table: $db.expectedIncomeReceiptParts,
                $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
                joinBuilder: joinBuilder,
                $removeJoinBuilderFromRootComposer:
                    $removeJoinBuilderFromRootComposer,
              ),
        );
    return f(composer);
  }

  Expression<bool> gamaeyasRefs(
    Expression<bool> Function($$GamaeyasTableFilterComposer f) f,
  ) {
    final $$GamaeyasTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.gamaeyas,
      getReferencedColumn: (t) => t.payoutTransactionId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$GamaeyasTableFilterComposer(
            $db: $db,
            $table: $db.gamaeyas,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<bool> gamaeyaPaymentsRefs(
    Expression<bool> Function($$GamaeyaPaymentsTableFilterComposer f) f,
  ) {
    final $$GamaeyaPaymentsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.gamaeyaPayments,
      getReferencedColumn: (t) => t.transactionId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$GamaeyaPaymentsTableFilterComposer(
            $db: $db,
            $table: $db.gamaeyaPayments,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<bool> gamaeyaRefundsRefs(
    Expression<bool> Function($$GamaeyaRefundsTableFilterComposer f) f,
  ) {
    final $$GamaeyaRefundsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.gamaeyaRefunds,
      getReferencedColumn: (t) => t.transactionId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$GamaeyaRefundsTableFilterComposer(
            $db: $db,
            $table: $db.gamaeyaRefunds,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$TransactionsTableOrderingComposer
    extends Composer<_$AppDatabase, $TransactionsTable> {
  $$TransactionsTableOrderingComposer({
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

  ColumnOrderings<int> get amount => $composableBuilder(
    column: $table.amount,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get description => $composableBuilder(
    column: $table.description,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get kind => $composableBuilder(
    column: $table.kind,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get source => $composableBuilder(
    column: $table.source,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get note => $composableBuilder(
    column: $table.note,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get foreignAmount => $composableBuilder(
    column: $table.foreignAmount,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get foreignCurrency => $composableBuilder(
    column: $table.foreignCurrency,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );

  $$CategoriesTableOrderingComposer get categoryId {
    final $$CategoriesTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.categoryId,
      referencedTable: $db.categories,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$CategoriesTableOrderingComposer(
            $db: $db,
            $table: $db.categories,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$TransactionsTableAnnotationComposer
    extends Composer<_$AppDatabase, $TransactionsTable> {
  $$TransactionsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<int> get amount =>
      $composableBuilder(column: $table.amount, builder: (column) => column);

  GeneratedColumn<String> get description => $composableBuilder(
    column: $table.description,
    builder: (column) => column,
  );

  GeneratedColumn<String> get kind =>
      $composableBuilder(column: $table.kind, builder: (column) => column);

  GeneratedColumn<String> get source =>
      $composableBuilder(column: $table.source, builder: (column) => column);

  GeneratedColumn<String> get note =>
      $composableBuilder(column: $table.note, builder: (column) => column);

  GeneratedColumn<double> get foreignAmount => $composableBuilder(
    column: $table.foreignAmount,
    builder: (column) => column,
  );

  GeneratedColumn<String> get foreignCurrency => $composableBuilder(
    column: $table.foreignCurrency,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  $$CategoriesTableAnnotationComposer get categoryId {
    final $$CategoriesTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.categoryId,
      referencedTable: $db.categories,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$CategoriesTableAnnotationComposer(
            $db: $db,
            $table: $db.categories,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  Expression<T> debtPaymentsRefs<T extends Object>(
    Expression<T> Function($$DebtPaymentsTableAnnotationComposer a) f,
  ) {
    final $$DebtPaymentsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.debtPayments,
      getReferencedColumn: (t) => t.transactionId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$DebtPaymentsTableAnnotationComposer(
            $db: $db,
            $table: $db.debtPayments,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<T> expectedIncomeReceiptsRefs<T extends Object>(
    Expression<T> Function($$ExpectedIncomeReceiptsTableAnnotationComposer a) f,
  ) {
    final $$ExpectedIncomeReceiptsTableAnnotationComposer composer =
        $composerBuilder(
          composer: this,
          getCurrentColumn: (t) => t.id,
          referencedTable: $db.expectedIncomeReceipts,
          getReferencedColumn: (t) => t.transactionId,
          builder:
              (
                joinBuilder, {
                $addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer,
              }) => $$ExpectedIncomeReceiptsTableAnnotationComposer(
                $db: $db,
                $table: $db.expectedIncomeReceipts,
                $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
                joinBuilder: joinBuilder,
                $removeJoinBuilderFromRootComposer:
                    $removeJoinBuilderFromRootComposer,
              ),
        );
    return f(composer);
  }

  Expression<T> expectedIncomeReceiptPartsRefs<T extends Object>(
    Expression<T> Function(
      $$ExpectedIncomeReceiptPartsTableAnnotationComposer a,
    )
    f,
  ) {
    final $$ExpectedIncomeReceiptPartsTableAnnotationComposer composer =
        $composerBuilder(
          composer: this,
          getCurrentColumn: (t) => t.id,
          referencedTable: $db.expectedIncomeReceiptParts,
          getReferencedColumn: (t) => t.transactionId,
          builder:
              (
                joinBuilder, {
                $addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer,
              }) => $$ExpectedIncomeReceiptPartsTableAnnotationComposer(
                $db: $db,
                $table: $db.expectedIncomeReceiptParts,
                $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
                joinBuilder: joinBuilder,
                $removeJoinBuilderFromRootComposer:
                    $removeJoinBuilderFromRootComposer,
              ),
        );
    return f(composer);
  }

  Expression<T> gamaeyasRefs<T extends Object>(
    Expression<T> Function($$GamaeyasTableAnnotationComposer a) f,
  ) {
    final $$GamaeyasTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.gamaeyas,
      getReferencedColumn: (t) => t.payoutTransactionId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$GamaeyasTableAnnotationComposer(
            $db: $db,
            $table: $db.gamaeyas,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<T> gamaeyaPaymentsRefs<T extends Object>(
    Expression<T> Function($$GamaeyaPaymentsTableAnnotationComposer a) f,
  ) {
    final $$GamaeyaPaymentsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.gamaeyaPayments,
      getReferencedColumn: (t) => t.transactionId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$GamaeyaPaymentsTableAnnotationComposer(
            $db: $db,
            $table: $db.gamaeyaPayments,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<T> gamaeyaRefundsRefs<T extends Object>(
    Expression<T> Function($$GamaeyaRefundsTableAnnotationComposer a) f,
  ) {
    final $$GamaeyaRefundsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.gamaeyaRefunds,
      getReferencedColumn: (t) => t.transactionId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$GamaeyaRefundsTableAnnotationComposer(
            $db: $db,
            $table: $db.gamaeyaRefunds,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$TransactionsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $TransactionsTable,
          TransactionData,
          $$TransactionsTableFilterComposer,
          $$TransactionsTableOrderingComposer,
          $$TransactionsTableAnnotationComposer,
          $$TransactionsTableCreateCompanionBuilder,
          $$TransactionsTableUpdateCompanionBuilder,
          (TransactionData, $$TransactionsTableReferences),
          TransactionData,
          PrefetchHooks Function({
            bool categoryId,
            bool debtPaymentsRefs,
            bool expectedIncomeReceiptsRefs,
            bool expectedIncomeReceiptPartsRefs,
            bool gamaeyasRefs,
            bool gamaeyaPaymentsRefs,
            bool gamaeyaRefundsRefs,
          })
        > {
  $$TransactionsTableTableManager(_$AppDatabase db, $TransactionsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$TransactionsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$TransactionsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$TransactionsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<int> amount = const Value.absent(),
                Value<String> description = const Value.absent(),
                Value<int> categoryId = const Value.absent(),
                Value<String> kind = const Value.absent(),
                Value<String> source = const Value.absent(),
                Value<String?> note = const Value.absent(),
                Value<double?> foreignAmount = const Value.absent(),
                Value<String?> foreignCurrency = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
              }) => TransactionsCompanion(
                id: id,
                amount: amount,
                description: description,
                categoryId: categoryId,
                kind: kind,
                source: source,
                note: note,
                foreignAmount: foreignAmount,
                foreignCurrency: foreignCurrency,
                createdAt: createdAt,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required int amount,
                required String description,
                required int categoryId,
                required String kind,
                required String source,
                Value<String?> note = const Value.absent(),
                Value<double?> foreignAmount = const Value.absent(),
                Value<String?> foreignCurrency = const Value.absent(),
                required DateTime createdAt,
              }) => TransactionsCompanion.insert(
                id: id,
                amount: amount,
                description: description,
                categoryId: categoryId,
                kind: kind,
                source: source,
                note: note,
                foreignAmount: foreignAmount,
                foreignCurrency: foreignCurrency,
                createdAt: createdAt,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$TransactionsTable, TransactionData>(table),
                  $$TransactionsTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback:
              ({
                categoryId = false,
                debtPaymentsRefs = false,
                expectedIncomeReceiptsRefs = false,
                expectedIncomeReceiptPartsRefs = false,
                gamaeyasRefs = false,
                gamaeyaPaymentsRefs = false,
                gamaeyaRefundsRefs = false,
              }) {
                return PrefetchHooks(
                  db: db,
                  explicitlyWatchedTables: [
                    if (debtPaymentsRefs) db.debtPayments,
                    if (expectedIncomeReceiptsRefs) db.expectedIncomeReceipts,
                    if (expectedIncomeReceiptPartsRefs)
                      db.expectedIncomeReceiptParts,
                    if (gamaeyasRefs) db.gamaeyas,
                    if (gamaeyaPaymentsRefs) db.gamaeyaPayments,
                    if (gamaeyaRefundsRefs) db.gamaeyaRefunds,
                  ],
                  addJoins:
                      <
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
                        if (categoryId) {
                          state =
                              state.withJoin(
                                    currentTable: table,
                                    currentColumn: table.categoryId,
                                    referencedTable:
                                        $$TransactionsTableReferences
                                            ._categoryIdTable(db),
                                    referencedColumn:
                                        $$TransactionsTableReferences
                                            ._categoryIdTable(db)
                                            .id,
                                  )
                                  as T;
                        }

                        return state;
                      },
                  getPrefetchedDataCallback: (items) async {
                    return [
                      if (debtPaymentsRefs)
                        await $_getPrefetchedDataByColumns<
                          TransactionData,
                          $TransactionsTable,
                          DebtPaymentData,
                          $DebtPaymentsTable
                        >(
                          currentTable: table,
                          referencedTable: $$TransactionsTableReferences
                              ._debtPaymentsRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$TransactionsTableReferences(
                                db,
                                table,
                                p0,
                              ).debtPaymentsRefs,
                          currentColumn: 'id',
                          referencedColumn: 'transaction_id',
                          typedResults: items,
                        ),
                      if (expectedIncomeReceiptsRefs)
                        await $_getPrefetchedDataByColumns<
                          TransactionData,
                          $TransactionsTable,
                          ExpectedIncomeReceiptData,
                          $ExpectedIncomeReceiptsTable
                        >(
                          currentTable: table,
                          referencedTable: $$TransactionsTableReferences
                              ._expectedIncomeReceiptsRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$TransactionsTableReferences(
                                db,
                                table,
                                p0,
                              ).expectedIncomeReceiptsRefs,
                          currentColumn: 'id',
                          referencedColumn: 'transaction_id',
                          typedResults: items,
                        ),
                      if (expectedIncomeReceiptPartsRefs)
                        await $_getPrefetchedDataByColumns<
                          TransactionData,
                          $TransactionsTable,
                          ExpectedIncomeReceiptPartData,
                          $ExpectedIncomeReceiptPartsTable
                        >(
                          currentTable: table,
                          referencedTable: $$TransactionsTableReferences
                              ._expectedIncomeReceiptPartsRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$TransactionsTableReferences(
                                db,
                                table,
                                p0,
                              ).expectedIncomeReceiptPartsRefs,
                          currentColumn: 'id',
                          referencedColumn: 'transaction_id',
                          typedResults: items,
                        ),
                      if (gamaeyasRefs)
                        await $_getPrefetchedDataByColumns<
                          TransactionData,
                          $TransactionsTable,
                          GamaeyaData,
                          $GamaeyasTable
                        >(
                          currentTable: table,
                          referencedTable: $$TransactionsTableReferences
                              ._gamaeyasRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$TransactionsTableReferences(
                                db,
                                table,
                                p0,
                              ).gamaeyasRefs,
                          currentColumn: 'id',
                          referencedColumn: 'payout_transaction_id',
                          typedResults: items,
                        ),
                      if (gamaeyaPaymentsRefs)
                        await $_getPrefetchedDataByColumns<
                          TransactionData,
                          $TransactionsTable,
                          GamaeyaPaymentData,
                          $GamaeyaPaymentsTable
                        >(
                          currentTable: table,
                          referencedTable: $$TransactionsTableReferences
                              ._gamaeyaPaymentsRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$TransactionsTableReferences(
                                db,
                                table,
                                p0,
                              ).gamaeyaPaymentsRefs,
                          currentColumn: 'id',
                          referencedColumn: 'transaction_id',
                          typedResults: items,
                        ),
                      if (gamaeyaRefundsRefs)
                        await $_getPrefetchedDataByColumns<
                          TransactionData,
                          $TransactionsTable,
                          GamaeyaRefundData,
                          $GamaeyaRefundsTable
                        >(
                          currentTable: table,
                          referencedTable: $$TransactionsTableReferences
                              ._gamaeyaRefundsRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$TransactionsTableReferences(
                                db,
                                table,
                                p0,
                              ).gamaeyaRefundsRefs,
                          currentColumn: 'id',
                          referencedColumn: 'transaction_id',
                          typedResults: items,
                        ),
                    ];
                  },
                );
              },
        ),
      );
}

typedef $$TransactionsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $TransactionsTable,
      TransactionData,
      $$TransactionsTableFilterComposer,
      $$TransactionsTableOrderingComposer,
      $$TransactionsTableAnnotationComposer,
      $$TransactionsTableCreateCompanionBuilder,
      $$TransactionsTableUpdateCompanionBuilder,
      (TransactionData, $$TransactionsTableReferences),
      TransactionData,
      PrefetchHooks Function({
        bool categoryId,
        bool debtPaymentsRefs,
        bool expectedIncomeReceiptsRefs,
        bool expectedIncomeReceiptPartsRefs,
        bool gamaeyasRefs,
        bool gamaeyaPaymentsRefs,
        bool gamaeyaRefundsRefs,
      })
    >;
typedef $$UserRulesTableCreateCompanionBuilder =
    UserRulesCompanion Function({
      Value<int> id,
      required String keyword,
      required int categoryId,
      Value<DateTime> createdAt,
    });
typedef $$UserRulesTableUpdateCompanionBuilder =
    UserRulesCompanion Function({
      Value<int> id,
      Value<String> keyword,
      Value<int> categoryId,
      Value<DateTime> createdAt,
    });

final class $$UserRulesTableReferences
    extends BaseReferences<_$AppDatabase, $UserRulesTable, UserRuleData> {
  $$UserRulesTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static $CategoriesTable _categoryIdTable(_$AppDatabase db) =>
      db.categories.createAlias('user_rules__category_id__categories__id');

  $$CategoriesTableProcessedTableManager get categoryId {
    final $_column = $_itemColumn<int>('category_id')!;

    final manager = $$CategoriesTableTableManager(
      $_db,
      $_db.categories,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_categoryIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }
}

class $$UserRulesTableFilterComposer
    extends Composer<_$AppDatabase, $UserRulesTable> {
  $$UserRulesTableFilterComposer({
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

  ColumnFilters<String> get keyword => $composableBuilder(
    column: $table.keyword,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnFilters(column),
  );

  $$CategoriesTableFilterComposer get categoryId {
    final $$CategoriesTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.categoryId,
      referencedTable: $db.categories,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$CategoriesTableFilterComposer(
            $db: $db,
            $table: $db.categories,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$UserRulesTableOrderingComposer
    extends Composer<_$AppDatabase, $UserRulesTable> {
  $$UserRulesTableOrderingComposer({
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

  ColumnOrderings<String> get keyword => $composableBuilder(
    column: $table.keyword,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );

  $$CategoriesTableOrderingComposer get categoryId {
    final $$CategoriesTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.categoryId,
      referencedTable: $db.categories,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$CategoriesTableOrderingComposer(
            $db: $db,
            $table: $db.categories,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$UserRulesTableAnnotationComposer
    extends Composer<_$AppDatabase, $UserRulesTable> {
  $$UserRulesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get keyword =>
      $composableBuilder(column: $table.keyword, builder: (column) => column);

  GeneratedColumn<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  $$CategoriesTableAnnotationComposer get categoryId {
    final $$CategoriesTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.categoryId,
      referencedTable: $db.categories,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$CategoriesTableAnnotationComposer(
            $db: $db,
            $table: $db.categories,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$UserRulesTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $UserRulesTable,
          UserRuleData,
          $$UserRulesTableFilterComposer,
          $$UserRulesTableOrderingComposer,
          $$UserRulesTableAnnotationComposer,
          $$UserRulesTableCreateCompanionBuilder,
          $$UserRulesTableUpdateCompanionBuilder,
          (UserRuleData, $$UserRulesTableReferences),
          UserRuleData,
          PrefetchHooks Function({bool categoryId})
        > {
  $$UserRulesTableTableManager(_$AppDatabase db, $UserRulesTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$UserRulesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$UserRulesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$UserRulesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<String> keyword = const Value.absent(),
                Value<int> categoryId = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
              }) => UserRulesCompanion(
                id: id,
                keyword: keyword,
                categoryId: categoryId,
                createdAt: createdAt,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required String keyword,
                required int categoryId,
                Value<DateTime> createdAt = const Value.absent(),
              }) => UserRulesCompanion.insert(
                id: id,
                keyword: keyword,
                categoryId: categoryId,
                createdAt: createdAt,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$UserRulesTable, UserRuleData>(table),
                  $$UserRulesTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({categoryId = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [],
              addJoins:
                  <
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
                    if (categoryId) {
                      state =
                          state.withJoin(
                                currentTable: table,
                                currentColumn: table.categoryId,
                                referencedTable: $$UserRulesTableReferences
                                    ._categoryIdTable(db),
                                referencedColumn: $$UserRulesTableReferences
                                    ._categoryIdTable(db)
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

typedef $$UserRulesTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $UserRulesTable,
      UserRuleData,
      $$UserRulesTableFilterComposer,
      $$UserRulesTableOrderingComposer,
      $$UserRulesTableAnnotationComposer,
      $$UserRulesTableCreateCompanionBuilder,
      $$UserRulesTableUpdateCompanionBuilder,
      (UserRuleData, $$UserRulesTableReferences),
      UserRuleData,
      PrefetchHooks Function({bool categoryId})
    >;
typedef $$MonthBudgetsTableCreateCompanionBuilder =
    MonthBudgetsCompanion Function({
      required String yearMonth,
      required int amount,
      Value<int> rowid,
    });
typedef $$MonthBudgetsTableUpdateCompanionBuilder =
    MonthBudgetsCompanion Function({
      Value<String> yearMonth,
      Value<int> amount,
      Value<int> rowid,
    });

class $$MonthBudgetsTableFilterComposer
    extends Composer<_$AppDatabase, $MonthBudgetsTable> {
  $$MonthBudgetsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get yearMonth => $composableBuilder(
    column: $table.yearMonth,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get amount => $composableBuilder(
    column: $table.amount,
    builder: (column) => ColumnFilters(column),
  );
}

class $$MonthBudgetsTableOrderingComposer
    extends Composer<_$AppDatabase, $MonthBudgetsTable> {
  $$MonthBudgetsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get yearMonth => $composableBuilder(
    column: $table.yearMonth,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get amount => $composableBuilder(
    column: $table.amount,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$MonthBudgetsTableAnnotationComposer
    extends Composer<_$AppDatabase, $MonthBudgetsTable> {
  $$MonthBudgetsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get yearMonth =>
      $composableBuilder(column: $table.yearMonth, builder: (column) => column);

  GeneratedColumn<int> get amount =>
      $composableBuilder(column: $table.amount, builder: (column) => column);
}

class $$MonthBudgetsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $MonthBudgetsTable,
          MonthBudgetData,
          $$MonthBudgetsTableFilterComposer,
          $$MonthBudgetsTableOrderingComposer,
          $$MonthBudgetsTableAnnotationComposer,
          $$MonthBudgetsTableCreateCompanionBuilder,
          $$MonthBudgetsTableUpdateCompanionBuilder,
          (
            MonthBudgetData,
            BaseReferences<_$AppDatabase, $MonthBudgetsTable, MonthBudgetData>,
          ),
          MonthBudgetData,
          PrefetchHooks Function()
        > {
  $$MonthBudgetsTableTableManager(_$AppDatabase db, $MonthBudgetsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$MonthBudgetsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$MonthBudgetsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$MonthBudgetsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> yearMonth = const Value.absent(),
                Value<int> amount = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => MonthBudgetsCompanion(
                yearMonth: yearMonth,
                amount: amount,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String yearMonth,
                required int amount,
                Value<int> rowid = const Value.absent(),
              }) => MonthBudgetsCompanion.insert(
                yearMonth: yearMonth,
                amount: amount,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$MonthBudgetsTable, MonthBudgetData>(table),
                  BaseReferences<
                    _$AppDatabase,
                    $MonthBudgetsTable,
                    MonthBudgetData
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$MonthBudgetsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $MonthBudgetsTable,
      MonthBudgetData,
      $$MonthBudgetsTableFilterComposer,
      $$MonthBudgetsTableOrderingComposer,
      $$MonthBudgetsTableAnnotationComposer,
      $$MonthBudgetsTableCreateCompanionBuilder,
      $$MonthBudgetsTableUpdateCompanionBuilder,
      (
        MonthBudgetData,
        BaseReferences<_$AppDatabase, $MonthBudgetsTable, MonthBudgetData>,
      ),
      MonthBudgetData,
      PrefetchHooks Function()
    >;
typedef $$GoalsTableCreateCompanionBuilder =
    GoalsCompanion Function({
      Value<int> id,
      required String name,
      required int targetAmount,
      required int monthlySaving,
      required DateTime createdAt,
      Value<String?> icon,
    });
typedef $$GoalsTableUpdateCompanionBuilder =
    GoalsCompanion Function({
      Value<int> id,
      Value<String> name,
      Value<int> targetAmount,
      Value<int> monthlySaving,
      Value<DateTime> createdAt,
      Value<String?> icon,
    });

final class $$GoalsTableReferences
    extends BaseReferences<_$AppDatabase, $GoalsTable, GoalData> {
  $$GoalsTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static MultiTypedResultKey<$GoalSavingsTable, List<GoalSavingData>>
  _goalSavingsRefsTable(_$AppDatabase db) => MultiTypedResultKey.fromTable(
    db.goalSavings,
    aliasName: 'goals__id__goal_savings__goal_id',
  );

  $$GoalSavingsTableProcessedTableManager get goalSavingsRefs {
    final manager = $$GoalSavingsTableTableManager(
      $_db,
      $_db.goalSavings,
    ).filter((f) => f.goalId.id.sqlEquals($_itemColumn<int>('id')!));

    final cache = $_typedResult.readTableOrNull(_goalSavingsRefsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }
}

class $$GoalsTableFilterComposer extends Composer<_$AppDatabase, $GoalsTable> {
  $$GoalsTableFilterComposer({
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

  ColumnFilters<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get targetAmount => $composableBuilder(
    column: $table.targetAmount,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get monthlySaving => $composableBuilder(
    column: $table.monthlySaving,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get icon => $composableBuilder(
    column: $table.icon,
    builder: (column) => ColumnFilters(column),
  );

  Expression<bool> goalSavingsRefs(
    Expression<bool> Function($$GoalSavingsTableFilterComposer f) f,
  ) {
    final $$GoalSavingsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.goalSavings,
      getReferencedColumn: (t) => t.goalId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$GoalSavingsTableFilterComposer(
            $db: $db,
            $table: $db.goalSavings,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$GoalsTableOrderingComposer
    extends Composer<_$AppDatabase, $GoalsTable> {
  $$GoalsTableOrderingComposer({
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

  ColumnOrderings<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get targetAmount => $composableBuilder(
    column: $table.targetAmount,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get monthlySaving => $composableBuilder(
    column: $table.monthlySaving,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get icon => $composableBuilder(
    column: $table.icon,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$GoalsTableAnnotationComposer
    extends Composer<_$AppDatabase, $GoalsTable> {
  $$GoalsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get name =>
      $composableBuilder(column: $table.name, builder: (column) => column);

  GeneratedColumn<int> get targetAmount => $composableBuilder(
    column: $table.targetAmount,
    builder: (column) => column,
  );

  GeneratedColumn<int> get monthlySaving => $composableBuilder(
    column: $table.monthlySaving,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  GeneratedColumn<String> get icon =>
      $composableBuilder(column: $table.icon, builder: (column) => column);

  Expression<T> goalSavingsRefs<T extends Object>(
    Expression<T> Function($$GoalSavingsTableAnnotationComposer a) f,
  ) {
    final $$GoalSavingsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.goalSavings,
      getReferencedColumn: (t) => t.goalId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$GoalSavingsTableAnnotationComposer(
            $db: $db,
            $table: $db.goalSavings,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$GoalsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $GoalsTable,
          GoalData,
          $$GoalsTableFilterComposer,
          $$GoalsTableOrderingComposer,
          $$GoalsTableAnnotationComposer,
          $$GoalsTableCreateCompanionBuilder,
          $$GoalsTableUpdateCompanionBuilder,
          (GoalData, $$GoalsTableReferences),
          GoalData,
          PrefetchHooks Function({bool goalSavingsRefs})
        > {
  $$GoalsTableTableManager(_$AppDatabase db, $GoalsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$GoalsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$GoalsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$GoalsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<String> name = const Value.absent(),
                Value<int> targetAmount = const Value.absent(),
                Value<int> monthlySaving = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
                Value<String?> icon = const Value.absent(),
              }) => GoalsCompanion(
                id: id,
                name: name,
                targetAmount: targetAmount,
                monthlySaving: monthlySaving,
                createdAt: createdAt,
                icon: icon,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required String name,
                required int targetAmount,
                required int monthlySaving,
                required DateTime createdAt,
                Value<String?> icon = const Value.absent(),
              }) => GoalsCompanion.insert(
                id: id,
                name: name,
                targetAmount: targetAmount,
                monthlySaving: monthlySaving,
                createdAt: createdAt,
                icon: icon,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$GoalsTable, GoalData>(table),
                  $$GoalsTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({goalSavingsRefs = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [if (goalSavingsRefs) db.goalSavings],
              addJoins: null,
              getPrefetchedDataCallback: (items) async {
                return [
                  if (goalSavingsRefs)
                    await $_getPrefetchedDataByColumns<
                      GoalData,
                      $GoalsTable,
                      GoalSavingData,
                      $GoalSavingsTable
                    >(
                      currentTable: table,
                      referencedTable: $$GoalsTableReferences
                          ._goalSavingsRefsTable(db),
                      managerFromTypedResult: (p0) =>
                          $$GoalsTableReferences(db, table, p0).goalSavingsRefs,
                      currentColumn: 'id',
                      referencedColumn: 'goal_id',
                      typedResults: items,
                    ),
                ];
              },
            );
          },
        ),
      );
}

typedef $$GoalsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $GoalsTable,
      GoalData,
      $$GoalsTableFilterComposer,
      $$GoalsTableOrderingComposer,
      $$GoalsTableAnnotationComposer,
      $$GoalsTableCreateCompanionBuilder,
      $$GoalsTableUpdateCompanionBuilder,
      (GoalData, $$GoalsTableReferences),
      GoalData,
      PrefetchHooks Function({bool goalSavingsRefs})
    >;
typedef $$GoalSavingsTableCreateCompanionBuilder =
    GoalSavingsCompanion Function({
      Value<int> id,
      required int goalId,
      required int amount,
      required DateTime savedAt,
    });
typedef $$GoalSavingsTableUpdateCompanionBuilder =
    GoalSavingsCompanion Function({
      Value<int> id,
      Value<int> goalId,
      Value<int> amount,
      Value<DateTime> savedAt,
    });

final class $$GoalSavingsTableReferences
    extends BaseReferences<_$AppDatabase, $GoalSavingsTable, GoalSavingData> {
  $$GoalSavingsTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static $GoalsTable _goalIdTable(_$AppDatabase db) =>
      db.goals.createAlias('goal_savings__goal_id__goals__id');

  $$GoalsTableProcessedTableManager get goalId {
    final $_column = $_itemColumn<int>('goal_id')!;

    final manager = $$GoalsTableTableManager(
      $_db,
      $_db.goals,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_goalIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }
}

class $$GoalSavingsTableFilterComposer
    extends Composer<_$AppDatabase, $GoalSavingsTable> {
  $$GoalSavingsTableFilterComposer({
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

  ColumnFilters<int> get amount => $composableBuilder(
    column: $table.amount,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get savedAt => $composableBuilder(
    column: $table.savedAt,
    builder: (column) => ColumnFilters(column),
  );

  $$GoalsTableFilterComposer get goalId {
    final $$GoalsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.goalId,
      referencedTable: $db.goals,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$GoalsTableFilterComposer(
            $db: $db,
            $table: $db.goals,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$GoalSavingsTableOrderingComposer
    extends Composer<_$AppDatabase, $GoalSavingsTable> {
  $$GoalSavingsTableOrderingComposer({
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

  ColumnOrderings<int> get amount => $composableBuilder(
    column: $table.amount,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get savedAt => $composableBuilder(
    column: $table.savedAt,
    builder: (column) => ColumnOrderings(column),
  );

  $$GoalsTableOrderingComposer get goalId {
    final $$GoalsTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.goalId,
      referencedTable: $db.goals,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$GoalsTableOrderingComposer(
            $db: $db,
            $table: $db.goals,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$GoalSavingsTableAnnotationComposer
    extends Composer<_$AppDatabase, $GoalSavingsTable> {
  $$GoalSavingsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<int> get amount =>
      $composableBuilder(column: $table.amount, builder: (column) => column);

  GeneratedColumn<DateTime> get savedAt =>
      $composableBuilder(column: $table.savedAt, builder: (column) => column);

  $$GoalsTableAnnotationComposer get goalId {
    final $$GoalsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.goalId,
      referencedTable: $db.goals,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$GoalsTableAnnotationComposer(
            $db: $db,
            $table: $db.goals,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$GoalSavingsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $GoalSavingsTable,
          GoalSavingData,
          $$GoalSavingsTableFilterComposer,
          $$GoalSavingsTableOrderingComposer,
          $$GoalSavingsTableAnnotationComposer,
          $$GoalSavingsTableCreateCompanionBuilder,
          $$GoalSavingsTableUpdateCompanionBuilder,
          (GoalSavingData, $$GoalSavingsTableReferences),
          GoalSavingData,
          PrefetchHooks Function({bool goalId})
        > {
  $$GoalSavingsTableTableManager(_$AppDatabase db, $GoalSavingsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$GoalSavingsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$GoalSavingsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$GoalSavingsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<int> goalId = const Value.absent(),
                Value<int> amount = const Value.absent(),
                Value<DateTime> savedAt = const Value.absent(),
              }) => GoalSavingsCompanion(
                id: id,
                goalId: goalId,
                amount: amount,
                savedAt: savedAt,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required int goalId,
                required int amount,
                required DateTime savedAt,
              }) => GoalSavingsCompanion.insert(
                id: id,
                goalId: goalId,
                amount: amount,
                savedAt: savedAt,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$GoalSavingsTable, GoalSavingData>(table),
                  $$GoalSavingsTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({goalId = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [],
              addJoins:
                  <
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
                    if (goalId) {
                      state =
                          state.withJoin(
                                currentTable: table,
                                currentColumn: table.goalId,
                                referencedTable: $$GoalSavingsTableReferences
                                    ._goalIdTable(db),
                                referencedColumn: $$GoalSavingsTableReferences
                                    ._goalIdTable(db)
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

typedef $$GoalSavingsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $GoalSavingsTable,
      GoalSavingData,
      $$GoalSavingsTableFilterComposer,
      $$GoalSavingsTableOrderingComposer,
      $$GoalSavingsTableAnnotationComposer,
      $$GoalSavingsTableCreateCompanionBuilder,
      $$GoalSavingsTableUpdateCompanionBuilder,
      (GoalSavingData, $$GoalSavingsTableReferences),
      GoalSavingData,
      PrefetchHooks Function({bool goalId})
    >;
typedef $$RemindersTableCreateCompanionBuilder =
    RemindersCompanion Function({
      Value<int> id,
      required String name,
      required int amount,
      required DateTime dueDate,
      required String repeat,
      required int leadDays,
    });
typedef $$RemindersTableUpdateCompanionBuilder =
    RemindersCompanion Function({
      Value<int> id,
      Value<String> name,
      Value<int> amount,
      Value<DateTime> dueDate,
      Value<String> repeat,
      Value<int> leadDays,
    });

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

  ColumnFilters<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get amount => $composableBuilder(
    column: $table.amount,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get dueDate => $composableBuilder(
    column: $table.dueDate,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get repeat => $composableBuilder(
    column: $table.repeat,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get leadDays => $composableBuilder(
    column: $table.leadDays,
    builder: (column) => ColumnFilters(column),
  );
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

  ColumnOrderings<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get amount => $composableBuilder(
    column: $table.amount,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get dueDate => $composableBuilder(
    column: $table.dueDate,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get repeat => $composableBuilder(
    column: $table.repeat,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get leadDays => $composableBuilder(
    column: $table.leadDays,
    builder: (column) => ColumnOrderings(column),
  );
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

  GeneratedColumn<String> get name =>
      $composableBuilder(column: $table.name, builder: (column) => column);

  GeneratedColumn<int> get amount =>
      $composableBuilder(column: $table.amount, builder: (column) => column);

  GeneratedColumn<DateTime> get dueDate =>
      $composableBuilder(column: $table.dueDate, builder: (column) => column);

  GeneratedColumn<String> get repeat =>
      $composableBuilder(column: $table.repeat, builder: (column) => column);

  GeneratedColumn<int> get leadDays =>
      $composableBuilder(column: $table.leadDays, builder: (column) => column);
}

class $$RemindersTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $RemindersTable,
          ReminderData,
          $$RemindersTableFilterComposer,
          $$RemindersTableOrderingComposer,
          $$RemindersTableAnnotationComposer,
          $$RemindersTableCreateCompanionBuilder,
          $$RemindersTableUpdateCompanionBuilder,
          (
            ReminderData,
            BaseReferences<_$AppDatabase, $RemindersTable, ReminderData>,
          ),
          ReminderData,
          PrefetchHooks Function()
        > {
  $$RemindersTableTableManager(_$AppDatabase db, $RemindersTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$RemindersTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$RemindersTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$RemindersTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<String> name = const Value.absent(),
                Value<int> amount = const Value.absent(),
                Value<DateTime> dueDate = const Value.absent(),
                Value<String> repeat = const Value.absent(),
                Value<int> leadDays = const Value.absent(),
              }) => RemindersCompanion(
                id: id,
                name: name,
                amount: amount,
                dueDate: dueDate,
                repeat: repeat,
                leadDays: leadDays,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required String name,
                required int amount,
                required DateTime dueDate,
                required String repeat,
                required int leadDays,
              }) => RemindersCompanion.insert(
                id: id,
                name: name,
                amount: amount,
                dueDate: dueDate,
                repeat: repeat,
                leadDays: leadDays,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$RemindersTable, ReminderData>(table),
                  BaseReferences<_$AppDatabase, $RemindersTable, ReminderData>(
                    db,
                    table,
                    e,
                  ),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$RemindersTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $RemindersTable,
      ReminderData,
      $$RemindersTableFilterComposer,
      $$RemindersTableOrderingComposer,
      $$RemindersTableAnnotationComposer,
      $$RemindersTableCreateCompanionBuilder,
      $$RemindersTableUpdateCompanionBuilder,
      (
        ReminderData,
        BaseReferences<_$AppDatabase, $RemindersTable, ReminderData>,
      ),
      ReminderData,
      PrefetchHooks Function()
    >;
typedef $$DebtsTableCreateCompanionBuilder =
    DebtsCompanion Function({
      Value<int> id,
      required String personName,
      required String direction,
      required int totalAmount,
      Value<DateTime?> dueDate,
      Value<int> leadDays,
      Value<bool> reminderEnabled,
      Value<bool> archived,
      required DateTime createdAt,
      Value<DateTime?> updatedAt,
    });
typedef $$DebtsTableUpdateCompanionBuilder =
    DebtsCompanion Function({
      Value<int> id,
      Value<String> personName,
      Value<String> direction,
      Value<int> totalAmount,
      Value<DateTime?> dueDate,
      Value<int> leadDays,
      Value<bool> reminderEnabled,
      Value<bool> archived,
      Value<DateTime> createdAt,
      Value<DateTime?> updatedAt,
    });

final class $$DebtsTableReferences
    extends BaseReferences<_$AppDatabase, $DebtsTable, DebtData> {
  $$DebtsTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static MultiTypedResultKey<$DebtPaymentsTable, List<DebtPaymentData>>
  _debtPaymentsRefsTable(_$AppDatabase db) => MultiTypedResultKey.fromTable(
    db.debtPayments,
    aliasName: 'debts__id__debt_payments__debt_id',
  );

  $$DebtPaymentsTableProcessedTableManager get debtPaymentsRefs {
    final manager = $$DebtPaymentsTableTableManager(
      $_db,
      $_db.debtPayments,
    ).filter((f) => f.debtId.id.sqlEquals($_itemColumn<int>('id')!));

    final cache = $_typedResult.readTableOrNull(_debtPaymentsRefsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }
}

class $$DebtsTableFilterComposer extends Composer<_$AppDatabase, $DebtsTable> {
  $$DebtsTableFilterComposer({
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

  ColumnFilters<String> get personName => $composableBuilder(
    column: $table.personName,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get direction => $composableBuilder(
    column: $table.direction,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get totalAmount => $composableBuilder(
    column: $table.totalAmount,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get dueDate => $composableBuilder(
    column: $table.dueDate,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get leadDays => $composableBuilder(
    column: $table.leadDays,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get reminderEnabled => $composableBuilder(
    column: $table.reminderEnabled,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get archived => $composableBuilder(
    column: $table.archived,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnFilters(column),
  );

  Expression<bool> debtPaymentsRefs(
    Expression<bool> Function($$DebtPaymentsTableFilterComposer f) f,
  ) {
    final $$DebtPaymentsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.debtPayments,
      getReferencedColumn: (t) => t.debtId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$DebtPaymentsTableFilterComposer(
            $db: $db,
            $table: $db.debtPayments,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$DebtsTableOrderingComposer
    extends Composer<_$AppDatabase, $DebtsTable> {
  $$DebtsTableOrderingComposer({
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

  ColumnOrderings<String> get personName => $composableBuilder(
    column: $table.personName,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get direction => $composableBuilder(
    column: $table.direction,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get totalAmount => $composableBuilder(
    column: $table.totalAmount,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get dueDate => $composableBuilder(
    column: $table.dueDate,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get leadDays => $composableBuilder(
    column: $table.leadDays,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get reminderEnabled => $composableBuilder(
    column: $table.reminderEnabled,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get archived => $composableBuilder(
    column: $table.archived,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$DebtsTableAnnotationComposer
    extends Composer<_$AppDatabase, $DebtsTable> {
  $$DebtsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get personName => $composableBuilder(
    column: $table.personName,
    builder: (column) => column,
  );

  GeneratedColumn<String> get direction =>
      $composableBuilder(column: $table.direction, builder: (column) => column);

  GeneratedColumn<int> get totalAmount => $composableBuilder(
    column: $table.totalAmount,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get dueDate =>
      $composableBuilder(column: $table.dueDate, builder: (column) => column);

  GeneratedColumn<int> get leadDays =>
      $composableBuilder(column: $table.leadDays, builder: (column) => column);

  GeneratedColumn<bool> get reminderEnabled => $composableBuilder(
    column: $table.reminderEnabled,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get archived =>
      $composableBuilder(column: $table.archived, builder: (column) => column);

  GeneratedColumn<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  GeneratedColumn<DateTime> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);

  Expression<T> debtPaymentsRefs<T extends Object>(
    Expression<T> Function($$DebtPaymentsTableAnnotationComposer a) f,
  ) {
    final $$DebtPaymentsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.debtPayments,
      getReferencedColumn: (t) => t.debtId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$DebtPaymentsTableAnnotationComposer(
            $db: $db,
            $table: $db.debtPayments,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$DebtsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $DebtsTable,
          DebtData,
          $$DebtsTableFilterComposer,
          $$DebtsTableOrderingComposer,
          $$DebtsTableAnnotationComposer,
          $$DebtsTableCreateCompanionBuilder,
          $$DebtsTableUpdateCompanionBuilder,
          (DebtData, $$DebtsTableReferences),
          DebtData,
          PrefetchHooks Function({bool debtPaymentsRefs})
        > {
  $$DebtsTableTableManager(_$AppDatabase db, $DebtsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$DebtsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$DebtsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$DebtsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<String> personName = const Value.absent(),
                Value<String> direction = const Value.absent(),
                Value<int> totalAmount = const Value.absent(),
                Value<DateTime?> dueDate = const Value.absent(),
                Value<int> leadDays = const Value.absent(),
                Value<bool> reminderEnabled = const Value.absent(),
                Value<bool> archived = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
                Value<DateTime?> updatedAt = const Value.absent(),
              }) => DebtsCompanion(
                id: id,
                personName: personName,
                direction: direction,
                totalAmount: totalAmount,
                dueDate: dueDate,
                leadDays: leadDays,
                reminderEnabled: reminderEnabled,
                archived: archived,
                createdAt: createdAt,
                updatedAt: updatedAt,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required String personName,
                required String direction,
                required int totalAmount,
                Value<DateTime?> dueDate = const Value.absent(),
                Value<int> leadDays = const Value.absent(),
                Value<bool> reminderEnabled = const Value.absent(),
                Value<bool> archived = const Value.absent(),
                required DateTime createdAt,
                Value<DateTime?> updatedAt = const Value.absent(),
              }) => DebtsCompanion.insert(
                id: id,
                personName: personName,
                direction: direction,
                totalAmount: totalAmount,
                dueDate: dueDate,
                leadDays: leadDays,
                reminderEnabled: reminderEnabled,
                archived: archived,
                createdAt: createdAt,
                updatedAt: updatedAt,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$DebtsTable, DebtData>(table),
                  $$DebtsTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({debtPaymentsRefs = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [if (debtPaymentsRefs) db.debtPayments],
              addJoins: null,
              getPrefetchedDataCallback: (items) async {
                return [
                  if (debtPaymentsRefs)
                    await $_getPrefetchedDataByColumns<
                      DebtData,
                      $DebtsTable,
                      DebtPaymentData,
                      $DebtPaymentsTable
                    >(
                      currentTable: table,
                      referencedTable: $$DebtsTableReferences
                          ._debtPaymentsRefsTable(db),
                      managerFromTypedResult: (p0) => $$DebtsTableReferences(
                        db,
                        table,
                        p0,
                      ).debtPaymentsRefs,
                      currentColumn: 'id',
                      referencedColumn: 'debt_id',
                      typedResults: items,
                    ),
                ];
              },
            );
          },
        ),
      );
}

typedef $$DebtsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $DebtsTable,
      DebtData,
      $$DebtsTableFilterComposer,
      $$DebtsTableOrderingComposer,
      $$DebtsTableAnnotationComposer,
      $$DebtsTableCreateCompanionBuilder,
      $$DebtsTableUpdateCompanionBuilder,
      (DebtData, $$DebtsTableReferences),
      DebtData,
      PrefetchHooks Function({bool debtPaymentsRefs})
    >;
typedef $$DebtPaymentsTableCreateCompanionBuilder =
    DebtPaymentsCompanion Function({
      Value<int> id,
      required int debtId,
      required int amount,
      required DateTime paidAt,
      Value<int?> transactionId,
    });
typedef $$DebtPaymentsTableUpdateCompanionBuilder =
    DebtPaymentsCompanion Function({
      Value<int> id,
      Value<int> debtId,
      Value<int> amount,
      Value<DateTime> paidAt,
      Value<int?> transactionId,
    });

final class $$DebtPaymentsTableReferences
    extends BaseReferences<_$AppDatabase, $DebtPaymentsTable, DebtPaymentData> {
  $$DebtPaymentsTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static $DebtsTable _debtIdTable(_$AppDatabase db) =>
      db.debts.createAlias('debt_payments__debt_id__debts__id');

  $$DebtsTableProcessedTableManager get debtId {
    final $_column = $_itemColumn<int>('debt_id')!;

    final manager = $$DebtsTableTableManager(
      $_db,
      $_db.debts,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_debtIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }

  static $TransactionsTable _transactionIdTable(_$AppDatabase db) => db
      .transactions
      .createAlias('debt_payments__transaction_id__transactions__id');

  $$TransactionsTableProcessedTableManager? get transactionId {
    final $_column = $_itemColumn<int>('transaction_id');
    if ($_column == null) return null;
    final manager = $$TransactionsTableTableManager(
      $_db,
      $_db.transactions,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_transactionIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }
}

class $$DebtPaymentsTableFilterComposer
    extends Composer<_$AppDatabase, $DebtPaymentsTable> {
  $$DebtPaymentsTableFilterComposer({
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

  ColumnFilters<int> get amount => $composableBuilder(
    column: $table.amount,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get paidAt => $composableBuilder(
    column: $table.paidAt,
    builder: (column) => ColumnFilters(column),
  );

  $$DebtsTableFilterComposer get debtId {
    final $$DebtsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.debtId,
      referencedTable: $db.debts,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$DebtsTableFilterComposer(
            $db: $db,
            $table: $db.debts,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$TransactionsTableFilterComposer get transactionId {
    final $$TransactionsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.transactionId,
      referencedTable: $db.transactions,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$TransactionsTableFilterComposer(
            $db: $db,
            $table: $db.transactions,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$DebtPaymentsTableOrderingComposer
    extends Composer<_$AppDatabase, $DebtPaymentsTable> {
  $$DebtPaymentsTableOrderingComposer({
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

  ColumnOrderings<int> get amount => $composableBuilder(
    column: $table.amount,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get paidAt => $composableBuilder(
    column: $table.paidAt,
    builder: (column) => ColumnOrderings(column),
  );

  $$DebtsTableOrderingComposer get debtId {
    final $$DebtsTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.debtId,
      referencedTable: $db.debts,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$DebtsTableOrderingComposer(
            $db: $db,
            $table: $db.debts,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$TransactionsTableOrderingComposer get transactionId {
    final $$TransactionsTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.transactionId,
      referencedTable: $db.transactions,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$TransactionsTableOrderingComposer(
            $db: $db,
            $table: $db.transactions,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$DebtPaymentsTableAnnotationComposer
    extends Composer<_$AppDatabase, $DebtPaymentsTable> {
  $$DebtPaymentsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<int> get amount =>
      $composableBuilder(column: $table.amount, builder: (column) => column);

  GeneratedColumn<DateTime> get paidAt =>
      $composableBuilder(column: $table.paidAt, builder: (column) => column);

  $$DebtsTableAnnotationComposer get debtId {
    final $$DebtsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.debtId,
      referencedTable: $db.debts,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$DebtsTableAnnotationComposer(
            $db: $db,
            $table: $db.debts,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$TransactionsTableAnnotationComposer get transactionId {
    final $$TransactionsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.transactionId,
      referencedTable: $db.transactions,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$TransactionsTableAnnotationComposer(
            $db: $db,
            $table: $db.transactions,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$DebtPaymentsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $DebtPaymentsTable,
          DebtPaymentData,
          $$DebtPaymentsTableFilterComposer,
          $$DebtPaymentsTableOrderingComposer,
          $$DebtPaymentsTableAnnotationComposer,
          $$DebtPaymentsTableCreateCompanionBuilder,
          $$DebtPaymentsTableUpdateCompanionBuilder,
          (DebtPaymentData, $$DebtPaymentsTableReferences),
          DebtPaymentData,
          PrefetchHooks Function({bool debtId, bool transactionId})
        > {
  $$DebtPaymentsTableTableManager(_$AppDatabase db, $DebtPaymentsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$DebtPaymentsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$DebtPaymentsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$DebtPaymentsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<int> debtId = const Value.absent(),
                Value<int> amount = const Value.absent(),
                Value<DateTime> paidAt = const Value.absent(),
                Value<int?> transactionId = const Value.absent(),
              }) => DebtPaymentsCompanion(
                id: id,
                debtId: debtId,
                amount: amount,
                paidAt: paidAt,
                transactionId: transactionId,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required int debtId,
                required int amount,
                required DateTime paidAt,
                Value<int?> transactionId = const Value.absent(),
              }) => DebtPaymentsCompanion.insert(
                id: id,
                debtId: debtId,
                amount: amount,
                paidAt: paidAt,
                transactionId: transactionId,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$DebtPaymentsTable, DebtPaymentData>(table),
                  $$DebtPaymentsTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({debtId = false, transactionId = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [],
              addJoins:
                  <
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
                    if (debtId) {
                      state =
                          state.withJoin(
                                currentTable: table,
                                currentColumn: table.debtId,
                                referencedTable: $$DebtPaymentsTableReferences
                                    ._debtIdTable(db),
                                referencedColumn: $$DebtPaymentsTableReferences
                                    ._debtIdTable(db)
                                    .id,
                              )
                              as T;
                    }
                    if (transactionId) {
                      state =
                          state.withJoin(
                                currentTable: table,
                                currentColumn: table.transactionId,
                                referencedTable: $$DebtPaymentsTableReferences
                                    ._transactionIdTable(db),
                                referencedColumn: $$DebtPaymentsTableReferences
                                    ._transactionIdTable(db)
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

typedef $$DebtPaymentsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $DebtPaymentsTable,
      DebtPaymentData,
      $$DebtPaymentsTableFilterComposer,
      $$DebtPaymentsTableOrderingComposer,
      $$DebtPaymentsTableAnnotationComposer,
      $$DebtPaymentsTableCreateCompanionBuilder,
      $$DebtPaymentsTableUpdateCompanionBuilder,
      (DebtPaymentData, $$DebtPaymentsTableReferences),
      DebtPaymentData,
      PrefetchHooks Function({bool debtId, bool transactionId})
    >;
typedef $$ExpectedIncomePlansTableCreateCompanionBuilder =
    ExpectedIncomePlansCompanion Function({
      Value<int> id,
      required String name,
      required int amount,
      required String frequency,
      required DateTime firstDueDate,
      Value<bool> reminderEnabled,
      Value<int> reminderOffsetDays,
      required DateTime createdAt,
      Value<DateTime?> deletedAt,
    });
typedef $$ExpectedIncomePlansTableUpdateCompanionBuilder =
    ExpectedIncomePlansCompanion Function({
      Value<int> id,
      Value<String> name,
      Value<int> amount,
      Value<String> frequency,
      Value<DateTime> firstDueDate,
      Value<bool> reminderEnabled,
      Value<int> reminderOffsetDays,
      Value<DateTime> createdAt,
      Value<DateTime?> deletedAt,
    });

final class $$ExpectedIncomePlansTableReferences
    extends
        BaseReferences<
          _$AppDatabase,
          $ExpectedIncomePlansTable,
          ExpectedIncomePlanData
        > {
  $$ExpectedIncomePlansTableReferences(
    super.$_db,
    super.$_table,
    super.$_typedResult,
  );

  static MultiTypedResultKey<
    $ExpectedIncomeReceiptsTable,
    List<ExpectedIncomeReceiptData>
  >
  _expectedIncomeReceiptsRefsTable(_$AppDatabase db) =>
      MultiTypedResultKey.fromTable(
        db.expectedIncomeReceipts,
        aliasName:
            'expected_income_plans__id__expected_income_receipts__plan_id',
      );

  $$ExpectedIncomeReceiptsTableProcessedTableManager
  get expectedIncomeReceiptsRefs {
    final manager = $$ExpectedIncomeReceiptsTableTableManager(
      $_db,
      $_db.expectedIncomeReceipts,
    ).filter((f) => f.planId.id.sqlEquals($_itemColumn<int>('id')!));

    final cache = $_typedResult.readTableOrNull(
      _expectedIncomeReceiptsRefsTable($_db),
    );
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }
}

class $$ExpectedIncomePlansTableFilterComposer
    extends Composer<_$AppDatabase, $ExpectedIncomePlansTable> {
  $$ExpectedIncomePlansTableFilterComposer({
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

  ColumnFilters<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get amount => $composableBuilder(
    column: $table.amount,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get frequency => $composableBuilder(
    column: $table.frequency,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get firstDueDate => $composableBuilder(
    column: $table.firstDueDate,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get reminderEnabled => $composableBuilder(
    column: $table.reminderEnabled,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get reminderOffsetDays => $composableBuilder(
    column: $table.reminderOffsetDays,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get deletedAt => $composableBuilder(
    column: $table.deletedAt,
    builder: (column) => ColumnFilters(column),
  );

  Expression<bool> expectedIncomeReceiptsRefs(
    Expression<bool> Function($$ExpectedIncomeReceiptsTableFilterComposer f) f,
  ) {
    final $$ExpectedIncomeReceiptsTableFilterComposer composer =
        $composerBuilder(
          composer: this,
          getCurrentColumn: (t) => t.id,
          referencedTable: $db.expectedIncomeReceipts,
          getReferencedColumn: (t) => t.planId,
          builder:
              (
                joinBuilder, {
                $addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer,
              }) => $$ExpectedIncomeReceiptsTableFilterComposer(
                $db: $db,
                $table: $db.expectedIncomeReceipts,
                $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
                joinBuilder: joinBuilder,
                $removeJoinBuilderFromRootComposer:
                    $removeJoinBuilderFromRootComposer,
              ),
        );
    return f(composer);
  }
}

class $$ExpectedIncomePlansTableOrderingComposer
    extends Composer<_$AppDatabase, $ExpectedIncomePlansTable> {
  $$ExpectedIncomePlansTableOrderingComposer({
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

  ColumnOrderings<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get amount => $composableBuilder(
    column: $table.amount,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get frequency => $composableBuilder(
    column: $table.frequency,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get firstDueDate => $composableBuilder(
    column: $table.firstDueDate,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get reminderEnabled => $composableBuilder(
    column: $table.reminderEnabled,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get reminderOffsetDays => $composableBuilder(
    column: $table.reminderOffsetDays,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get deletedAt => $composableBuilder(
    column: $table.deletedAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$ExpectedIncomePlansTableAnnotationComposer
    extends Composer<_$AppDatabase, $ExpectedIncomePlansTable> {
  $$ExpectedIncomePlansTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get name =>
      $composableBuilder(column: $table.name, builder: (column) => column);

  GeneratedColumn<int> get amount =>
      $composableBuilder(column: $table.amount, builder: (column) => column);

  GeneratedColumn<String> get frequency =>
      $composableBuilder(column: $table.frequency, builder: (column) => column);

  GeneratedColumn<DateTime> get firstDueDate => $composableBuilder(
    column: $table.firstDueDate,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get reminderEnabled => $composableBuilder(
    column: $table.reminderEnabled,
    builder: (column) => column,
  );

  GeneratedColumn<int> get reminderOffsetDays => $composableBuilder(
    column: $table.reminderOffsetDays,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  GeneratedColumn<DateTime> get deletedAt =>
      $composableBuilder(column: $table.deletedAt, builder: (column) => column);

  Expression<T> expectedIncomeReceiptsRefs<T extends Object>(
    Expression<T> Function($$ExpectedIncomeReceiptsTableAnnotationComposer a) f,
  ) {
    final $$ExpectedIncomeReceiptsTableAnnotationComposer composer =
        $composerBuilder(
          composer: this,
          getCurrentColumn: (t) => t.id,
          referencedTable: $db.expectedIncomeReceipts,
          getReferencedColumn: (t) => t.planId,
          builder:
              (
                joinBuilder, {
                $addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer,
              }) => $$ExpectedIncomeReceiptsTableAnnotationComposer(
                $db: $db,
                $table: $db.expectedIncomeReceipts,
                $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
                joinBuilder: joinBuilder,
                $removeJoinBuilderFromRootComposer:
                    $removeJoinBuilderFromRootComposer,
              ),
        );
    return f(composer);
  }
}

class $$ExpectedIncomePlansTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $ExpectedIncomePlansTable,
          ExpectedIncomePlanData,
          $$ExpectedIncomePlansTableFilterComposer,
          $$ExpectedIncomePlansTableOrderingComposer,
          $$ExpectedIncomePlansTableAnnotationComposer,
          $$ExpectedIncomePlansTableCreateCompanionBuilder,
          $$ExpectedIncomePlansTableUpdateCompanionBuilder,
          (ExpectedIncomePlanData, $$ExpectedIncomePlansTableReferences),
          ExpectedIncomePlanData,
          PrefetchHooks Function({bool expectedIncomeReceiptsRefs})
        > {
  $$ExpectedIncomePlansTableTableManager(
    _$AppDatabase db,
    $ExpectedIncomePlansTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$ExpectedIncomePlansTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$ExpectedIncomePlansTableOrderingComposer(
                $db: db,
                $table: table,
              ),
          createComputedFieldComposer: () =>
              $$ExpectedIncomePlansTableAnnotationComposer(
                $db: db,
                $table: table,
              ),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<String> name = const Value.absent(),
                Value<int> amount = const Value.absent(),
                Value<String> frequency = const Value.absent(),
                Value<DateTime> firstDueDate = const Value.absent(),
                Value<bool> reminderEnabled = const Value.absent(),
                Value<int> reminderOffsetDays = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
                Value<DateTime?> deletedAt = const Value.absent(),
              }) => ExpectedIncomePlansCompanion(
                id: id,
                name: name,
                amount: amount,
                frequency: frequency,
                firstDueDate: firstDueDate,
                reminderEnabled: reminderEnabled,
                reminderOffsetDays: reminderOffsetDays,
                createdAt: createdAt,
                deletedAt: deletedAt,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required String name,
                required int amount,
                required String frequency,
                required DateTime firstDueDate,
                Value<bool> reminderEnabled = const Value.absent(),
                Value<int> reminderOffsetDays = const Value.absent(),
                required DateTime createdAt,
                Value<DateTime?> deletedAt = const Value.absent(),
              }) => ExpectedIncomePlansCompanion.insert(
                id: id,
                name: name,
                amount: amount,
                frequency: frequency,
                firstDueDate: firstDueDate,
                reminderEnabled: reminderEnabled,
                reminderOffsetDays: reminderOffsetDays,
                createdAt: createdAt,
                deletedAt: deletedAt,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<
                    $ExpectedIncomePlansTable,
                    ExpectedIncomePlanData
                  >(table),
                  $$ExpectedIncomePlansTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({expectedIncomeReceiptsRefs = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [
                if (expectedIncomeReceiptsRefs) db.expectedIncomeReceipts,
              ],
              addJoins: null,
              getPrefetchedDataCallback: (items) async {
                return [
                  if (expectedIncomeReceiptsRefs)
                    await $_getPrefetchedDataByColumns<
                      ExpectedIncomePlanData,
                      $ExpectedIncomePlansTable,
                      ExpectedIncomeReceiptData,
                      $ExpectedIncomeReceiptsTable
                    >(
                      currentTable: table,
                      referencedTable: $$ExpectedIncomePlansTableReferences
                          ._expectedIncomeReceiptsRefsTable(db),
                      managerFromTypedResult: (p0) =>
                          $$ExpectedIncomePlansTableReferences(
                            db,
                            table,
                            p0,
                          ).expectedIncomeReceiptsRefs,
                      currentColumn: 'id',
                      referencedColumn: 'plan_id',
                      typedResults: items,
                    ),
                ];
              },
            );
          },
        ),
      );
}

typedef $$ExpectedIncomePlansTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $ExpectedIncomePlansTable,
      ExpectedIncomePlanData,
      $$ExpectedIncomePlansTableFilterComposer,
      $$ExpectedIncomePlansTableOrderingComposer,
      $$ExpectedIncomePlansTableAnnotationComposer,
      $$ExpectedIncomePlansTableCreateCompanionBuilder,
      $$ExpectedIncomePlansTableUpdateCompanionBuilder,
      (ExpectedIncomePlanData, $$ExpectedIncomePlansTableReferences),
      ExpectedIncomePlanData,
      PrefetchHooks Function({bool expectedIncomeReceiptsRefs})
    >;
typedef $$ExpectedIncomeReceiptsTableCreateCompanionBuilder =
    ExpectedIncomeReceiptsCompanion Function({
      Value<int> id,
      required int planId,
      required DateTime dueDate,
      required String status,
      Value<int?> receivedAmount,
      Value<DateTime?> receivedAt,
      Value<int?> transactionId,
      Value<DateTime?> nextDueDate,
    });
typedef $$ExpectedIncomeReceiptsTableUpdateCompanionBuilder =
    ExpectedIncomeReceiptsCompanion Function({
      Value<int> id,
      Value<int> planId,
      Value<DateTime> dueDate,
      Value<String> status,
      Value<int?> receivedAmount,
      Value<DateTime?> receivedAt,
      Value<int?> transactionId,
      Value<DateTime?> nextDueDate,
    });

final class $$ExpectedIncomeReceiptsTableReferences
    extends
        BaseReferences<
          _$AppDatabase,
          $ExpectedIncomeReceiptsTable,
          ExpectedIncomeReceiptData
        > {
  $$ExpectedIncomeReceiptsTableReferences(
    super.$_db,
    super.$_table,
    super.$_typedResult,
  );

  static $ExpectedIncomePlansTable _planIdTable(_$AppDatabase db) =>
      db.expectedIncomePlans.createAlias(
        'expected_income_receipts__plan_id__expected_income_plans__id',
      );

  $$ExpectedIncomePlansTableProcessedTableManager get planId {
    final $_column = $_itemColumn<int>('plan_id')!;

    final manager = $$ExpectedIncomePlansTableTableManager(
      $_db,
      $_db.expectedIncomePlans,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_planIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }

  static $TransactionsTable _transactionIdTable(_$AppDatabase db) =>
      db.transactions.createAlias(
        'expected_income_receipts__transaction_id__transactions__id',
      );

  $$TransactionsTableProcessedTableManager? get transactionId {
    final $_column = $_itemColumn<int>('transaction_id');
    if ($_column == null) return null;
    final manager = $$TransactionsTableTableManager(
      $_db,
      $_db.transactions,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_transactionIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }

  static MultiTypedResultKey<
    $ExpectedIncomeReceiptPartsTable,
    List<ExpectedIncomeReceiptPartData>
  >
  _expectedIncomeReceiptPartsRefsTable(
    _$AppDatabase db,
  ) => MultiTypedResultKey.fromTable(
    db.expectedIncomeReceiptParts,
    aliasName:
        'expected_income_receipts__id__expected_income_receipt_parts__receipt_id',
  );

  $$ExpectedIncomeReceiptPartsTableProcessedTableManager
  get expectedIncomeReceiptPartsRefs {
    final manager = $$ExpectedIncomeReceiptPartsTableTableManager(
      $_db,
      $_db.expectedIncomeReceiptParts,
    ).filter((f) => f.receiptId.id.sqlEquals($_itemColumn<int>('id')!));

    final cache = $_typedResult.readTableOrNull(
      _expectedIncomeReceiptPartsRefsTable($_db),
    );
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }
}

class $$ExpectedIncomeReceiptsTableFilterComposer
    extends Composer<_$AppDatabase, $ExpectedIncomeReceiptsTable> {
  $$ExpectedIncomeReceiptsTableFilterComposer({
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

  ColumnFilters<DateTime> get dueDate => $composableBuilder(
    column: $table.dueDate,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get status => $composableBuilder(
    column: $table.status,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get receivedAmount => $composableBuilder(
    column: $table.receivedAmount,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get receivedAt => $composableBuilder(
    column: $table.receivedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get nextDueDate => $composableBuilder(
    column: $table.nextDueDate,
    builder: (column) => ColumnFilters(column),
  );

  $$ExpectedIncomePlansTableFilterComposer get planId {
    final $$ExpectedIncomePlansTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.planId,
      referencedTable: $db.expectedIncomePlans,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ExpectedIncomePlansTableFilterComposer(
            $db: $db,
            $table: $db.expectedIncomePlans,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$TransactionsTableFilterComposer get transactionId {
    final $$TransactionsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.transactionId,
      referencedTable: $db.transactions,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$TransactionsTableFilterComposer(
            $db: $db,
            $table: $db.transactions,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  Expression<bool> expectedIncomeReceiptPartsRefs(
    Expression<bool> Function($$ExpectedIncomeReceiptPartsTableFilterComposer f)
    f,
  ) {
    final $$ExpectedIncomeReceiptPartsTableFilterComposer composer =
        $composerBuilder(
          composer: this,
          getCurrentColumn: (t) => t.id,
          referencedTable: $db.expectedIncomeReceiptParts,
          getReferencedColumn: (t) => t.receiptId,
          builder:
              (
                joinBuilder, {
                $addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer,
              }) => $$ExpectedIncomeReceiptPartsTableFilterComposer(
                $db: $db,
                $table: $db.expectedIncomeReceiptParts,
                $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
                joinBuilder: joinBuilder,
                $removeJoinBuilderFromRootComposer:
                    $removeJoinBuilderFromRootComposer,
              ),
        );
    return f(composer);
  }
}

class $$ExpectedIncomeReceiptsTableOrderingComposer
    extends Composer<_$AppDatabase, $ExpectedIncomeReceiptsTable> {
  $$ExpectedIncomeReceiptsTableOrderingComposer({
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

  ColumnOrderings<DateTime> get dueDate => $composableBuilder(
    column: $table.dueDate,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get status => $composableBuilder(
    column: $table.status,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get receivedAmount => $composableBuilder(
    column: $table.receivedAmount,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get receivedAt => $composableBuilder(
    column: $table.receivedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get nextDueDate => $composableBuilder(
    column: $table.nextDueDate,
    builder: (column) => ColumnOrderings(column),
  );

  $$ExpectedIncomePlansTableOrderingComposer get planId {
    final $$ExpectedIncomePlansTableOrderingComposer composer =
        $composerBuilder(
          composer: this,
          getCurrentColumn: (t) => t.planId,
          referencedTable: $db.expectedIncomePlans,
          getReferencedColumn: (t) => t.id,
          builder:
              (
                joinBuilder, {
                $addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer,
              }) => $$ExpectedIncomePlansTableOrderingComposer(
                $db: $db,
                $table: $db.expectedIncomePlans,
                $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
                joinBuilder: joinBuilder,
                $removeJoinBuilderFromRootComposer:
                    $removeJoinBuilderFromRootComposer,
              ),
        );
    return composer;
  }

  $$TransactionsTableOrderingComposer get transactionId {
    final $$TransactionsTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.transactionId,
      referencedTable: $db.transactions,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$TransactionsTableOrderingComposer(
            $db: $db,
            $table: $db.transactions,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$ExpectedIncomeReceiptsTableAnnotationComposer
    extends Composer<_$AppDatabase, $ExpectedIncomeReceiptsTable> {
  $$ExpectedIncomeReceiptsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<DateTime> get dueDate =>
      $composableBuilder(column: $table.dueDate, builder: (column) => column);

  GeneratedColumn<String> get status =>
      $composableBuilder(column: $table.status, builder: (column) => column);

  GeneratedColumn<int> get receivedAmount => $composableBuilder(
    column: $table.receivedAmount,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get receivedAt => $composableBuilder(
    column: $table.receivedAt,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get nextDueDate => $composableBuilder(
    column: $table.nextDueDate,
    builder: (column) => column,
  );

  $$ExpectedIncomePlansTableAnnotationComposer get planId {
    final $$ExpectedIncomePlansTableAnnotationComposer composer =
        $composerBuilder(
          composer: this,
          getCurrentColumn: (t) => t.planId,
          referencedTable: $db.expectedIncomePlans,
          getReferencedColumn: (t) => t.id,
          builder:
              (
                joinBuilder, {
                $addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer,
              }) => $$ExpectedIncomePlansTableAnnotationComposer(
                $db: $db,
                $table: $db.expectedIncomePlans,
                $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
                joinBuilder: joinBuilder,
                $removeJoinBuilderFromRootComposer:
                    $removeJoinBuilderFromRootComposer,
              ),
        );
    return composer;
  }

  $$TransactionsTableAnnotationComposer get transactionId {
    final $$TransactionsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.transactionId,
      referencedTable: $db.transactions,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$TransactionsTableAnnotationComposer(
            $db: $db,
            $table: $db.transactions,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  Expression<T> expectedIncomeReceiptPartsRefs<T extends Object>(
    Expression<T> Function(
      $$ExpectedIncomeReceiptPartsTableAnnotationComposer a,
    )
    f,
  ) {
    final $$ExpectedIncomeReceiptPartsTableAnnotationComposer composer =
        $composerBuilder(
          composer: this,
          getCurrentColumn: (t) => t.id,
          referencedTable: $db.expectedIncomeReceiptParts,
          getReferencedColumn: (t) => t.receiptId,
          builder:
              (
                joinBuilder, {
                $addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer,
              }) => $$ExpectedIncomeReceiptPartsTableAnnotationComposer(
                $db: $db,
                $table: $db.expectedIncomeReceiptParts,
                $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
                joinBuilder: joinBuilder,
                $removeJoinBuilderFromRootComposer:
                    $removeJoinBuilderFromRootComposer,
              ),
        );
    return f(composer);
  }
}

class $$ExpectedIncomeReceiptsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $ExpectedIncomeReceiptsTable,
          ExpectedIncomeReceiptData,
          $$ExpectedIncomeReceiptsTableFilterComposer,
          $$ExpectedIncomeReceiptsTableOrderingComposer,
          $$ExpectedIncomeReceiptsTableAnnotationComposer,
          $$ExpectedIncomeReceiptsTableCreateCompanionBuilder,
          $$ExpectedIncomeReceiptsTableUpdateCompanionBuilder,
          (ExpectedIncomeReceiptData, $$ExpectedIncomeReceiptsTableReferences),
          ExpectedIncomeReceiptData,
          PrefetchHooks Function({
            bool planId,
            bool transactionId,
            bool expectedIncomeReceiptPartsRefs,
          })
        > {
  $$ExpectedIncomeReceiptsTableTableManager(
    _$AppDatabase db,
    $ExpectedIncomeReceiptsTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$ExpectedIncomeReceiptsTableFilterComposer(
                $db: db,
                $table: table,
              ),
          createOrderingComposer: () =>
              $$ExpectedIncomeReceiptsTableOrderingComposer(
                $db: db,
                $table: table,
              ),
          createComputedFieldComposer: () =>
              $$ExpectedIncomeReceiptsTableAnnotationComposer(
                $db: db,
                $table: table,
              ),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<int> planId = const Value.absent(),
                Value<DateTime> dueDate = const Value.absent(),
                Value<String> status = const Value.absent(),
                Value<int?> receivedAmount = const Value.absent(),
                Value<DateTime?> receivedAt = const Value.absent(),
                Value<int?> transactionId = const Value.absent(),
                Value<DateTime?> nextDueDate = const Value.absent(),
              }) => ExpectedIncomeReceiptsCompanion(
                id: id,
                planId: planId,
                dueDate: dueDate,
                status: status,
                receivedAmount: receivedAmount,
                receivedAt: receivedAt,
                transactionId: transactionId,
                nextDueDate: nextDueDate,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required int planId,
                required DateTime dueDate,
                required String status,
                Value<int?> receivedAmount = const Value.absent(),
                Value<DateTime?> receivedAt = const Value.absent(),
                Value<int?> transactionId = const Value.absent(),
                Value<DateTime?> nextDueDate = const Value.absent(),
              }) => ExpectedIncomeReceiptsCompanion.insert(
                id: id,
                planId: planId,
                dueDate: dueDate,
                status: status,
                receivedAmount: receivedAmount,
                receivedAt: receivedAt,
                transactionId: transactionId,
                nextDueDate: nextDueDate,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<
                    $ExpectedIncomeReceiptsTable,
                    ExpectedIncomeReceiptData
                  >(table),
                  $$ExpectedIncomeReceiptsTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback:
              ({
                planId = false,
                transactionId = false,
                expectedIncomeReceiptPartsRefs = false,
              }) {
                return PrefetchHooks(
                  db: db,
                  explicitlyWatchedTables: [
                    if (expectedIncomeReceiptPartsRefs)
                      db.expectedIncomeReceiptParts,
                  ],
                  addJoins:
                      <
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
                        if (planId) {
                          state =
                              state.withJoin(
                                    currentTable: table,
                                    currentColumn: table.planId,
                                    referencedTable:
                                        $$ExpectedIncomeReceiptsTableReferences
                                            ._planIdTable(db),
                                    referencedColumn:
                                        $$ExpectedIncomeReceiptsTableReferences
                                            ._planIdTable(db)
                                            .id,
                                  )
                                  as T;
                        }
                        if (transactionId) {
                          state =
                              state.withJoin(
                                    currentTable: table,
                                    currentColumn: table.transactionId,
                                    referencedTable:
                                        $$ExpectedIncomeReceiptsTableReferences
                                            ._transactionIdTable(db),
                                    referencedColumn:
                                        $$ExpectedIncomeReceiptsTableReferences
                                            ._transactionIdTable(db)
                                            .id,
                                  )
                                  as T;
                        }

                        return state;
                      },
                  getPrefetchedDataCallback: (items) async {
                    return [
                      if (expectedIncomeReceiptPartsRefs)
                        await $_getPrefetchedDataByColumns<
                          ExpectedIncomeReceiptData,
                          $ExpectedIncomeReceiptsTable,
                          ExpectedIncomeReceiptPartData,
                          $ExpectedIncomeReceiptPartsTable
                        >(
                          currentTable: table,
                          referencedTable:
                              $$ExpectedIncomeReceiptsTableReferences
                                  ._expectedIncomeReceiptPartsRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$ExpectedIncomeReceiptsTableReferences(
                                db,
                                table,
                                p0,
                              ).expectedIncomeReceiptPartsRefs,
                          currentColumn: 'id',
                          referencedColumn: 'receipt_id',
                          typedResults: items,
                        ),
                    ];
                  },
                );
              },
        ),
      );
}

typedef $$ExpectedIncomeReceiptsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $ExpectedIncomeReceiptsTable,
      ExpectedIncomeReceiptData,
      $$ExpectedIncomeReceiptsTableFilterComposer,
      $$ExpectedIncomeReceiptsTableOrderingComposer,
      $$ExpectedIncomeReceiptsTableAnnotationComposer,
      $$ExpectedIncomeReceiptsTableCreateCompanionBuilder,
      $$ExpectedIncomeReceiptsTableUpdateCompanionBuilder,
      (ExpectedIncomeReceiptData, $$ExpectedIncomeReceiptsTableReferences),
      ExpectedIncomeReceiptData,
      PrefetchHooks Function({
        bool planId,
        bool transactionId,
        bool expectedIncomeReceiptPartsRefs,
      })
    >;
typedef $$ExpectedIncomeReceiptPartsTableCreateCompanionBuilder =
    ExpectedIncomeReceiptPartsCompanion Function({
      Value<int> id,
      required int receiptId,
      required int amount,
      required DateTime receivedAt,
      Value<int?> transactionId,
    });
typedef $$ExpectedIncomeReceiptPartsTableUpdateCompanionBuilder =
    ExpectedIncomeReceiptPartsCompanion Function({
      Value<int> id,
      Value<int> receiptId,
      Value<int> amount,
      Value<DateTime> receivedAt,
      Value<int?> transactionId,
    });

final class $$ExpectedIncomeReceiptPartsTableReferences
    extends
        BaseReferences<
          _$AppDatabase,
          $ExpectedIncomeReceiptPartsTable,
          ExpectedIncomeReceiptPartData
        > {
  $$ExpectedIncomeReceiptPartsTableReferences(
    super.$_db,
    super.$_table,
    super.$_typedResult,
  );

  static $ExpectedIncomeReceiptsTable _receiptIdTable(
    _$AppDatabase db,
  ) => db.expectedIncomeReceipts.createAlias(
    'expected_income_receipt_parts__receipt_id__expected_income_receipts__id',
  );

  $$ExpectedIncomeReceiptsTableProcessedTableManager get receiptId {
    final $_column = $_itemColumn<int>('receipt_id')!;

    final manager = $$ExpectedIncomeReceiptsTableTableManager(
      $_db,
      $_db.expectedIncomeReceipts,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_receiptIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }

  static $TransactionsTable _transactionIdTable(_$AppDatabase db) =>
      db.transactions.createAlias(
        'expected_income_receipt_parts__transaction_id__transactions__id',
      );

  $$TransactionsTableProcessedTableManager? get transactionId {
    final $_column = $_itemColumn<int>('transaction_id');
    if ($_column == null) return null;
    final manager = $$TransactionsTableTableManager(
      $_db,
      $_db.transactions,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_transactionIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }
}

class $$ExpectedIncomeReceiptPartsTableFilterComposer
    extends Composer<_$AppDatabase, $ExpectedIncomeReceiptPartsTable> {
  $$ExpectedIncomeReceiptPartsTableFilterComposer({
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

  ColumnFilters<int> get amount => $composableBuilder(
    column: $table.amount,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get receivedAt => $composableBuilder(
    column: $table.receivedAt,
    builder: (column) => ColumnFilters(column),
  );

  $$ExpectedIncomeReceiptsTableFilterComposer get receiptId {
    final $$ExpectedIncomeReceiptsTableFilterComposer composer =
        $composerBuilder(
          composer: this,
          getCurrentColumn: (t) => t.receiptId,
          referencedTable: $db.expectedIncomeReceipts,
          getReferencedColumn: (t) => t.id,
          builder:
              (
                joinBuilder, {
                $addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer,
              }) => $$ExpectedIncomeReceiptsTableFilterComposer(
                $db: $db,
                $table: $db.expectedIncomeReceipts,
                $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
                joinBuilder: joinBuilder,
                $removeJoinBuilderFromRootComposer:
                    $removeJoinBuilderFromRootComposer,
              ),
        );
    return composer;
  }

  $$TransactionsTableFilterComposer get transactionId {
    final $$TransactionsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.transactionId,
      referencedTable: $db.transactions,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$TransactionsTableFilterComposer(
            $db: $db,
            $table: $db.transactions,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$ExpectedIncomeReceiptPartsTableOrderingComposer
    extends Composer<_$AppDatabase, $ExpectedIncomeReceiptPartsTable> {
  $$ExpectedIncomeReceiptPartsTableOrderingComposer({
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

  ColumnOrderings<int> get amount => $composableBuilder(
    column: $table.amount,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get receivedAt => $composableBuilder(
    column: $table.receivedAt,
    builder: (column) => ColumnOrderings(column),
  );

  $$ExpectedIncomeReceiptsTableOrderingComposer get receiptId {
    final $$ExpectedIncomeReceiptsTableOrderingComposer composer =
        $composerBuilder(
          composer: this,
          getCurrentColumn: (t) => t.receiptId,
          referencedTable: $db.expectedIncomeReceipts,
          getReferencedColumn: (t) => t.id,
          builder:
              (
                joinBuilder, {
                $addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer,
              }) => $$ExpectedIncomeReceiptsTableOrderingComposer(
                $db: $db,
                $table: $db.expectedIncomeReceipts,
                $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
                joinBuilder: joinBuilder,
                $removeJoinBuilderFromRootComposer:
                    $removeJoinBuilderFromRootComposer,
              ),
        );
    return composer;
  }

  $$TransactionsTableOrderingComposer get transactionId {
    final $$TransactionsTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.transactionId,
      referencedTable: $db.transactions,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$TransactionsTableOrderingComposer(
            $db: $db,
            $table: $db.transactions,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$ExpectedIncomeReceiptPartsTableAnnotationComposer
    extends Composer<_$AppDatabase, $ExpectedIncomeReceiptPartsTable> {
  $$ExpectedIncomeReceiptPartsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<int> get amount =>
      $composableBuilder(column: $table.amount, builder: (column) => column);

  GeneratedColumn<DateTime> get receivedAt => $composableBuilder(
    column: $table.receivedAt,
    builder: (column) => column,
  );

  $$ExpectedIncomeReceiptsTableAnnotationComposer get receiptId {
    final $$ExpectedIncomeReceiptsTableAnnotationComposer composer =
        $composerBuilder(
          composer: this,
          getCurrentColumn: (t) => t.receiptId,
          referencedTable: $db.expectedIncomeReceipts,
          getReferencedColumn: (t) => t.id,
          builder:
              (
                joinBuilder, {
                $addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer,
              }) => $$ExpectedIncomeReceiptsTableAnnotationComposer(
                $db: $db,
                $table: $db.expectedIncomeReceipts,
                $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
                joinBuilder: joinBuilder,
                $removeJoinBuilderFromRootComposer:
                    $removeJoinBuilderFromRootComposer,
              ),
        );
    return composer;
  }

  $$TransactionsTableAnnotationComposer get transactionId {
    final $$TransactionsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.transactionId,
      referencedTable: $db.transactions,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$TransactionsTableAnnotationComposer(
            $db: $db,
            $table: $db.transactions,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$ExpectedIncomeReceiptPartsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $ExpectedIncomeReceiptPartsTable,
          ExpectedIncomeReceiptPartData,
          $$ExpectedIncomeReceiptPartsTableFilterComposer,
          $$ExpectedIncomeReceiptPartsTableOrderingComposer,
          $$ExpectedIncomeReceiptPartsTableAnnotationComposer,
          $$ExpectedIncomeReceiptPartsTableCreateCompanionBuilder,
          $$ExpectedIncomeReceiptPartsTableUpdateCompanionBuilder,
          (
            ExpectedIncomeReceiptPartData,
            $$ExpectedIncomeReceiptPartsTableReferences,
          ),
          ExpectedIncomeReceiptPartData,
          PrefetchHooks Function({bool receiptId, bool transactionId})
        > {
  $$ExpectedIncomeReceiptPartsTableTableManager(
    _$AppDatabase db,
    $ExpectedIncomeReceiptPartsTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$ExpectedIncomeReceiptPartsTableFilterComposer(
                $db: db,
                $table: table,
              ),
          createOrderingComposer: () =>
              $$ExpectedIncomeReceiptPartsTableOrderingComposer(
                $db: db,
                $table: table,
              ),
          createComputedFieldComposer: () =>
              $$ExpectedIncomeReceiptPartsTableAnnotationComposer(
                $db: db,
                $table: table,
              ),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<int> receiptId = const Value.absent(),
                Value<int> amount = const Value.absent(),
                Value<DateTime> receivedAt = const Value.absent(),
                Value<int?> transactionId = const Value.absent(),
              }) => ExpectedIncomeReceiptPartsCompanion(
                id: id,
                receiptId: receiptId,
                amount: amount,
                receivedAt: receivedAt,
                transactionId: transactionId,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required int receiptId,
                required int amount,
                required DateTime receivedAt,
                Value<int?> transactionId = const Value.absent(),
              }) => ExpectedIncomeReceiptPartsCompanion.insert(
                id: id,
                receiptId: receiptId,
                amount: amount,
                receivedAt: receivedAt,
                transactionId: transactionId,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<
                    $ExpectedIncomeReceiptPartsTable,
                    ExpectedIncomeReceiptPartData
                  >(table),
                  $$ExpectedIncomeReceiptPartsTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({receiptId = false, transactionId = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [],
              addJoins:
                  <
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
                    if (receiptId) {
                      state =
                          state.withJoin(
                                currentTable: table,
                                currentColumn: table.receiptId,
                                referencedTable:
                                    $$ExpectedIncomeReceiptPartsTableReferences
                                        ._receiptIdTable(db),
                                referencedColumn:
                                    $$ExpectedIncomeReceiptPartsTableReferences
                                        ._receiptIdTable(db)
                                        .id,
                              )
                              as T;
                    }
                    if (transactionId) {
                      state =
                          state.withJoin(
                                currentTable: table,
                                currentColumn: table.transactionId,
                                referencedTable:
                                    $$ExpectedIncomeReceiptPartsTableReferences
                                        ._transactionIdTable(db),
                                referencedColumn:
                                    $$ExpectedIncomeReceiptPartsTableReferences
                                        ._transactionIdTable(db)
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

typedef $$ExpectedIncomeReceiptPartsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $ExpectedIncomeReceiptPartsTable,
      ExpectedIncomeReceiptPartData,
      $$ExpectedIncomeReceiptPartsTableFilterComposer,
      $$ExpectedIncomeReceiptPartsTableOrderingComposer,
      $$ExpectedIncomeReceiptPartsTableAnnotationComposer,
      $$ExpectedIncomeReceiptPartsTableCreateCompanionBuilder,
      $$ExpectedIncomeReceiptPartsTableUpdateCompanionBuilder,
      (
        ExpectedIncomeReceiptPartData,
        $$ExpectedIncomeReceiptPartsTableReferences,
      ),
      ExpectedIncomeReceiptPartData,
      PrefetchHooks Function({bool receiptId, bool transactionId})
    >;
typedef $$GamaeyasTableCreateCompanionBuilder =
    GamaeyasCompanion Function({
      Value<int> id,
      required String name,
      required double monthlyAmount,
      required int totalMonths,
      required int payoutTurn,
      required DateTime startDate,
      required double payoutAmount,
      Value<int?> payoutTransactionId,
      Value<DateTime?> cancelledAt,
      Value<DateTime> createdAt,
    });
typedef $$GamaeyasTableUpdateCompanionBuilder =
    GamaeyasCompanion Function({
      Value<int> id,
      Value<String> name,
      Value<double> monthlyAmount,
      Value<int> totalMonths,
      Value<int> payoutTurn,
      Value<DateTime> startDate,
      Value<double> payoutAmount,
      Value<int?> payoutTransactionId,
      Value<DateTime?> cancelledAt,
      Value<DateTime> createdAt,
    });

final class $$GamaeyasTableReferences
    extends BaseReferences<_$AppDatabase, $GamaeyasTable, GamaeyaData> {
  $$GamaeyasTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static $TransactionsTable _payoutTransactionIdTable(_$AppDatabase db) => db
      .transactions
      .createAlias('gamaeyas__payout_transaction_id__transactions__id');

  $$TransactionsTableProcessedTableManager? get payoutTransactionId {
    final $_column = $_itemColumn<int>('payout_transaction_id');
    if ($_column == null) return null;
    final manager = $$TransactionsTableTableManager(
      $_db,
      $_db.transactions,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_payoutTransactionIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }

  static MultiTypedResultKey<$GamaeyaPaymentsTable, List<GamaeyaPaymentData>>
  _gamaeyaPaymentsRefsTable(_$AppDatabase db) => MultiTypedResultKey.fromTable(
    db.gamaeyaPayments,
    aliasName: 'gamaeyas__id__gamaeya_payments__gamaeya_id',
  );

  $$GamaeyaPaymentsTableProcessedTableManager get gamaeyaPaymentsRefs {
    final manager = $$GamaeyaPaymentsTableTableManager(
      $_db,
      $_db.gamaeyaPayments,
    ).filter((f) => f.gamaeyaId.id.sqlEquals($_itemColumn<int>('id')!));

    final cache = $_typedResult.readTableOrNull(
      _gamaeyaPaymentsRefsTable($_db),
    );
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }

  static MultiTypedResultKey<$GamaeyaRefundsTable, List<GamaeyaRefundData>>
  _gamaeyaRefundsRefsTable(_$AppDatabase db) => MultiTypedResultKey.fromTable(
    db.gamaeyaRefunds,
    aliasName: 'gamaeyas__id__gamaeya_refunds__gamaeya_id',
  );

  $$GamaeyaRefundsTableProcessedTableManager get gamaeyaRefundsRefs {
    final manager = $$GamaeyaRefundsTableTableManager(
      $_db,
      $_db.gamaeyaRefunds,
    ).filter((f) => f.gamaeyaId.id.sqlEquals($_itemColumn<int>('id')!));

    final cache = $_typedResult.readTableOrNull(_gamaeyaRefundsRefsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }
}

class $$GamaeyasTableFilterComposer
    extends Composer<_$AppDatabase, $GamaeyasTable> {
  $$GamaeyasTableFilterComposer({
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

  ColumnFilters<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get monthlyAmount => $composableBuilder(
    column: $table.monthlyAmount,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get totalMonths => $composableBuilder(
    column: $table.totalMonths,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get payoutTurn => $composableBuilder(
    column: $table.payoutTurn,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get startDate => $composableBuilder(
    column: $table.startDate,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get payoutAmount => $composableBuilder(
    column: $table.payoutAmount,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get cancelledAt => $composableBuilder(
    column: $table.cancelledAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnFilters(column),
  );

  $$TransactionsTableFilterComposer get payoutTransactionId {
    final $$TransactionsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.payoutTransactionId,
      referencedTable: $db.transactions,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$TransactionsTableFilterComposer(
            $db: $db,
            $table: $db.transactions,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  Expression<bool> gamaeyaPaymentsRefs(
    Expression<bool> Function($$GamaeyaPaymentsTableFilterComposer f) f,
  ) {
    final $$GamaeyaPaymentsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.gamaeyaPayments,
      getReferencedColumn: (t) => t.gamaeyaId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$GamaeyaPaymentsTableFilterComposer(
            $db: $db,
            $table: $db.gamaeyaPayments,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<bool> gamaeyaRefundsRefs(
    Expression<bool> Function($$GamaeyaRefundsTableFilterComposer f) f,
  ) {
    final $$GamaeyaRefundsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.gamaeyaRefunds,
      getReferencedColumn: (t) => t.gamaeyaId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$GamaeyaRefundsTableFilterComposer(
            $db: $db,
            $table: $db.gamaeyaRefunds,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$GamaeyasTableOrderingComposer
    extends Composer<_$AppDatabase, $GamaeyasTable> {
  $$GamaeyasTableOrderingComposer({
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

  ColumnOrderings<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get monthlyAmount => $composableBuilder(
    column: $table.monthlyAmount,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get totalMonths => $composableBuilder(
    column: $table.totalMonths,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get payoutTurn => $composableBuilder(
    column: $table.payoutTurn,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get startDate => $composableBuilder(
    column: $table.startDate,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get payoutAmount => $composableBuilder(
    column: $table.payoutAmount,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get cancelledAt => $composableBuilder(
    column: $table.cancelledAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );

  $$TransactionsTableOrderingComposer get payoutTransactionId {
    final $$TransactionsTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.payoutTransactionId,
      referencedTable: $db.transactions,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$TransactionsTableOrderingComposer(
            $db: $db,
            $table: $db.transactions,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$GamaeyasTableAnnotationComposer
    extends Composer<_$AppDatabase, $GamaeyasTable> {
  $$GamaeyasTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get name =>
      $composableBuilder(column: $table.name, builder: (column) => column);

  GeneratedColumn<double> get monthlyAmount => $composableBuilder(
    column: $table.monthlyAmount,
    builder: (column) => column,
  );

  GeneratedColumn<int> get totalMonths => $composableBuilder(
    column: $table.totalMonths,
    builder: (column) => column,
  );

  GeneratedColumn<int> get payoutTurn => $composableBuilder(
    column: $table.payoutTurn,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get startDate =>
      $composableBuilder(column: $table.startDate, builder: (column) => column);

  GeneratedColumn<double> get payoutAmount => $composableBuilder(
    column: $table.payoutAmount,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get cancelledAt => $composableBuilder(
    column: $table.cancelledAt,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  $$TransactionsTableAnnotationComposer get payoutTransactionId {
    final $$TransactionsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.payoutTransactionId,
      referencedTable: $db.transactions,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$TransactionsTableAnnotationComposer(
            $db: $db,
            $table: $db.transactions,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  Expression<T> gamaeyaPaymentsRefs<T extends Object>(
    Expression<T> Function($$GamaeyaPaymentsTableAnnotationComposer a) f,
  ) {
    final $$GamaeyaPaymentsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.gamaeyaPayments,
      getReferencedColumn: (t) => t.gamaeyaId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$GamaeyaPaymentsTableAnnotationComposer(
            $db: $db,
            $table: $db.gamaeyaPayments,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<T> gamaeyaRefundsRefs<T extends Object>(
    Expression<T> Function($$GamaeyaRefundsTableAnnotationComposer a) f,
  ) {
    final $$GamaeyaRefundsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.gamaeyaRefunds,
      getReferencedColumn: (t) => t.gamaeyaId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$GamaeyaRefundsTableAnnotationComposer(
            $db: $db,
            $table: $db.gamaeyaRefunds,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$GamaeyasTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $GamaeyasTable,
          GamaeyaData,
          $$GamaeyasTableFilterComposer,
          $$GamaeyasTableOrderingComposer,
          $$GamaeyasTableAnnotationComposer,
          $$GamaeyasTableCreateCompanionBuilder,
          $$GamaeyasTableUpdateCompanionBuilder,
          (GamaeyaData, $$GamaeyasTableReferences),
          GamaeyaData,
          PrefetchHooks Function({
            bool payoutTransactionId,
            bool gamaeyaPaymentsRefs,
            bool gamaeyaRefundsRefs,
          })
        > {
  $$GamaeyasTableTableManager(_$AppDatabase db, $GamaeyasTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$GamaeyasTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$GamaeyasTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$GamaeyasTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<String> name = const Value.absent(),
                Value<double> monthlyAmount = const Value.absent(),
                Value<int> totalMonths = const Value.absent(),
                Value<int> payoutTurn = const Value.absent(),
                Value<DateTime> startDate = const Value.absent(),
                Value<double> payoutAmount = const Value.absent(),
                Value<int?> payoutTransactionId = const Value.absent(),
                Value<DateTime?> cancelledAt = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
              }) => GamaeyasCompanion(
                id: id,
                name: name,
                monthlyAmount: monthlyAmount,
                totalMonths: totalMonths,
                payoutTurn: payoutTurn,
                startDate: startDate,
                payoutAmount: payoutAmount,
                payoutTransactionId: payoutTransactionId,
                cancelledAt: cancelledAt,
                createdAt: createdAt,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required String name,
                required double monthlyAmount,
                required int totalMonths,
                required int payoutTurn,
                required DateTime startDate,
                required double payoutAmount,
                Value<int?> payoutTransactionId = const Value.absent(),
                Value<DateTime?> cancelledAt = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
              }) => GamaeyasCompanion.insert(
                id: id,
                name: name,
                monthlyAmount: monthlyAmount,
                totalMonths: totalMonths,
                payoutTurn: payoutTurn,
                startDate: startDate,
                payoutAmount: payoutAmount,
                payoutTransactionId: payoutTransactionId,
                cancelledAt: cancelledAt,
                createdAt: createdAt,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$GamaeyasTable, GamaeyaData>(table),
                  $$GamaeyasTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback:
              ({
                payoutTransactionId = false,
                gamaeyaPaymentsRefs = false,
                gamaeyaRefundsRefs = false,
              }) {
                return PrefetchHooks(
                  db: db,
                  explicitlyWatchedTables: [
                    if (gamaeyaPaymentsRefs) db.gamaeyaPayments,
                    if (gamaeyaRefundsRefs) db.gamaeyaRefunds,
                  ],
                  addJoins:
                      <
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
                        if (payoutTransactionId) {
                          state =
                              state.withJoin(
                                    currentTable: table,
                                    currentColumn: table.payoutTransactionId,
                                    referencedTable: $$GamaeyasTableReferences
                                        ._payoutTransactionIdTable(db),
                                    referencedColumn: $$GamaeyasTableReferences
                                        ._payoutTransactionIdTable(db)
                                        .id,
                                  )
                                  as T;
                        }

                        return state;
                      },
                  getPrefetchedDataCallback: (items) async {
                    return [
                      if (gamaeyaPaymentsRefs)
                        await $_getPrefetchedDataByColumns<
                          GamaeyaData,
                          $GamaeyasTable,
                          GamaeyaPaymentData,
                          $GamaeyaPaymentsTable
                        >(
                          currentTable: table,
                          referencedTable: $$GamaeyasTableReferences
                              ._gamaeyaPaymentsRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$GamaeyasTableReferences(
                                db,
                                table,
                                p0,
                              ).gamaeyaPaymentsRefs,
                          currentColumn: 'id',
                          referencedColumn: 'gamaeya_id',
                          typedResults: items,
                        ),
                      if (gamaeyaRefundsRefs)
                        await $_getPrefetchedDataByColumns<
                          GamaeyaData,
                          $GamaeyasTable,
                          GamaeyaRefundData,
                          $GamaeyaRefundsTable
                        >(
                          currentTable: table,
                          referencedTable: $$GamaeyasTableReferences
                              ._gamaeyaRefundsRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$GamaeyasTableReferences(
                                db,
                                table,
                                p0,
                              ).gamaeyaRefundsRefs,
                          currentColumn: 'id',
                          referencedColumn: 'gamaeya_id',
                          typedResults: items,
                        ),
                    ];
                  },
                );
              },
        ),
      );
}

typedef $$GamaeyasTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $GamaeyasTable,
      GamaeyaData,
      $$GamaeyasTableFilterComposer,
      $$GamaeyasTableOrderingComposer,
      $$GamaeyasTableAnnotationComposer,
      $$GamaeyasTableCreateCompanionBuilder,
      $$GamaeyasTableUpdateCompanionBuilder,
      (GamaeyaData, $$GamaeyasTableReferences),
      GamaeyaData,
      PrefetchHooks Function({
        bool payoutTransactionId,
        bool gamaeyaPaymentsRefs,
        bool gamaeyaRefundsRefs,
      })
    >;
typedef $$GamaeyaPaymentsTableCreateCompanionBuilder =
    GamaeyaPaymentsCompanion Function({
      Value<int> id,
      required int gamaeyaId,
      required int monthNumber,
      Value<int?> transactionId,
      required DateTime paidAt,
    });
typedef $$GamaeyaPaymentsTableUpdateCompanionBuilder =
    GamaeyaPaymentsCompanion Function({
      Value<int> id,
      Value<int> gamaeyaId,
      Value<int> monthNumber,
      Value<int?> transactionId,
      Value<DateTime> paidAt,
    });

final class $$GamaeyaPaymentsTableReferences
    extends
        BaseReferences<
          _$AppDatabase,
          $GamaeyaPaymentsTable,
          GamaeyaPaymentData
        > {
  $$GamaeyaPaymentsTableReferences(
    super.$_db,
    super.$_table,
    super.$_typedResult,
  );

  static $GamaeyasTable _gamaeyaIdTable(_$AppDatabase db) =>
      db.gamaeyas.createAlias('gamaeya_payments__gamaeya_id__gamaeyas__id');

  $$GamaeyasTableProcessedTableManager get gamaeyaId {
    final $_column = $_itemColumn<int>('gamaeya_id')!;

    final manager = $$GamaeyasTableTableManager(
      $_db,
      $_db.gamaeyas,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_gamaeyaIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }

  static $TransactionsTable _transactionIdTable(_$AppDatabase db) => db
      .transactions
      .createAlias('gamaeya_payments__transaction_id__transactions__id');

  $$TransactionsTableProcessedTableManager? get transactionId {
    final $_column = $_itemColumn<int>('transaction_id');
    if ($_column == null) return null;
    final manager = $$TransactionsTableTableManager(
      $_db,
      $_db.transactions,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_transactionIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }
}

class $$GamaeyaPaymentsTableFilterComposer
    extends Composer<_$AppDatabase, $GamaeyaPaymentsTable> {
  $$GamaeyaPaymentsTableFilterComposer({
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

  ColumnFilters<int> get monthNumber => $composableBuilder(
    column: $table.monthNumber,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get paidAt => $composableBuilder(
    column: $table.paidAt,
    builder: (column) => ColumnFilters(column),
  );

  $$GamaeyasTableFilterComposer get gamaeyaId {
    final $$GamaeyasTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.gamaeyaId,
      referencedTable: $db.gamaeyas,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$GamaeyasTableFilterComposer(
            $db: $db,
            $table: $db.gamaeyas,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$TransactionsTableFilterComposer get transactionId {
    final $$TransactionsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.transactionId,
      referencedTable: $db.transactions,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$TransactionsTableFilterComposer(
            $db: $db,
            $table: $db.transactions,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$GamaeyaPaymentsTableOrderingComposer
    extends Composer<_$AppDatabase, $GamaeyaPaymentsTable> {
  $$GamaeyaPaymentsTableOrderingComposer({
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

  ColumnOrderings<int> get monthNumber => $composableBuilder(
    column: $table.monthNumber,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get paidAt => $composableBuilder(
    column: $table.paidAt,
    builder: (column) => ColumnOrderings(column),
  );

  $$GamaeyasTableOrderingComposer get gamaeyaId {
    final $$GamaeyasTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.gamaeyaId,
      referencedTable: $db.gamaeyas,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$GamaeyasTableOrderingComposer(
            $db: $db,
            $table: $db.gamaeyas,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$TransactionsTableOrderingComposer get transactionId {
    final $$TransactionsTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.transactionId,
      referencedTable: $db.transactions,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$TransactionsTableOrderingComposer(
            $db: $db,
            $table: $db.transactions,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$GamaeyaPaymentsTableAnnotationComposer
    extends Composer<_$AppDatabase, $GamaeyaPaymentsTable> {
  $$GamaeyaPaymentsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<int> get monthNumber => $composableBuilder(
    column: $table.monthNumber,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get paidAt =>
      $composableBuilder(column: $table.paidAt, builder: (column) => column);

  $$GamaeyasTableAnnotationComposer get gamaeyaId {
    final $$GamaeyasTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.gamaeyaId,
      referencedTable: $db.gamaeyas,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$GamaeyasTableAnnotationComposer(
            $db: $db,
            $table: $db.gamaeyas,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$TransactionsTableAnnotationComposer get transactionId {
    final $$TransactionsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.transactionId,
      referencedTable: $db.transactions,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$TransactionsTableAnnotationComposer(
            $db: $db,
            $table: $db.transactions,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$GamaeyaPaymentsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $GamaeyaPaymentsTable,
          GamaeyaPaymentData,
          $$GamaeyaPaymentsTableFilterComposer,
          $$GamaeyaPaymentsTableOrderingComposer,
          $$GamaeyaPaymentsTableAnnotationComposer,
          $$GamaeyaPaymentsTableCreateCompanionBuilder,
          $$GamaeyaPaymentsTableUpdateCompanionBuilder,
          (GamaeyaPaymentData, $$GamaeyaPaymentsTableReferences),
          GamaeyaPaymentData,
          PrefetchHooks Function({bool gamaeyaId, bool transactionId})
        > {
  $$GamaeyaPaymentsTableTableManager(
    _$AppDatabase db,
    $GamaeyaPaymentsTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$GamaeyaPaymentsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$GamaeyaPaymentsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$GamaeyaPaymentsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<int> gamaeyaId = const Value.absent(),
                Value<int> monthNumber = const Value.absent(),
                Value<int?> transactionId = const Value.absent(),
                Value<DateTime> paidAt = const Value.absent(),
              }) => GamaeyaPaymentsCompanion(
                id: id,
                gamaeyaId: gamaeyaId,
                monthNumber: monthNumber,
                transactionId: transactionId,
                paidAt: paidAt,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required int gamaeyaId,
                required int monthNumber,
                Value<int?> transactionId = const Value.absent(),
                required DateTime paidAt,
              }) => GamaeyaPaymentsCompanion.insert(
                id: id,
                gamaeyaId: gamaeyaId,
                monthNumber: monthNumber,
                transactionId: transactionId,
                paidAt: paidAt,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$GamaeyaPaymentsTable, GamaeyaPaymentData>(table),
                  $$GamaeyaPaymentsTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({gamaeyaId = false, transactionId = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [],
              addJoins:
                  <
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
                    if (gamaeyaId) {
                      state =
                          state.withJoin(
                                currentTable: table,
                                currentColumn: table.gamaeyaId,
                                referencedTable:
                                    $$GamaeyaPaymentsTableReferences
                                        ._gamaeyaIdTable(db),
                                referencedColumn:
                                    $$GamaeyaPaymentsTableReferences
                                        ._gamaeyaIdTable(db)
                                        .id,
                              )
                              as T;
                    }
                    if (transactionId) {
                      state =
                          state.withJoin(
                                currentTable: table,
                                currentColumn: table.transactionId,
                                referencedTable:
                                    $$GamaeyaPaymentsTableReferences
                                        ._transactionIdTable(db),
                                referencedColumn:
                                    $$GamaeyaPaymentsTableReferences
                                        ._transactionIdTable(db)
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

typedef $$GamaeyaPaymentsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $GamaeyaPaymentsTable,
      GamaeyaPaymentData,
      $$GamaeyaPaymentsTableFilterComposer,
      $$GamaeyaPaymentsTableOrderingComposer,
      $$GamaeyaPaymentsTableAnnotationComposer,
      $$GamaeyaPaymentsTableCreateCompanionBuilder,
      $$GamaeyaPaymentsTableUpdateCompanionBuilder,
      (GamaeyaPaymentData, $$GamaeyaPaymentsTableReferences),
      GamaeyaPaymentData,
      PrefetchHooks Function({bool gamaeyaId, bool transactionId})
    >;
typedef $$GamaeyaRefundsTableCreateCompanionBuilder =
    GamaeyaRefundsCompanion Function({
      Value<int> id,
      required int gamaeyaId,
      required int amount,
      Value<int?> transactionId,
      required DateTime refundedAt,
    });
typedef $$GamaeyaRefundsTableUpdateCompanionBuilder =
    GamaeyaRefundsCompanion Function({
      Value<int> id,
      Value<int> gamaeyaId,
      Value<int> amount,
      Value<int?> transactionId,
      Value<DateTime> refundedAt,
    });

final class $$GamaeyaRefundsTableReferences
    extends
        BaseReferences<_$AppDatabase, $GamaeyaRefundsTable, GamaeyaRefundData> {
  $$GamaeyaRefundsTableReferences(
    super.$_db,
    super.$_table,
    super.$_typedResult,
  );

  static $GamaeyasTable _gamaeyaIdTable(_$AppDatabase db) =>
      db.gamaeyas.createAlias('gamaeya_refunds__gamaeya_id__gamaeyas__id');

  $$GamaeyasTableProcessedTableManager get gamaeyaId {
    final $_column = $_itemColumn<int>('gamaeya_id')!;

    final manager = $$GamaeyasTableTableManager(
      $_db,
      $_db.gamaeyas,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_gamaeyaIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }

  static $TransactionsTable _transactionIdTable(_$AppDatabase db) => db
      .transactions
      .createAlias('gamaeya_refunds__transaction_id__transactions__id');

  $$TransactionsTableProcessedTableManager? get transactionId {
    final $_column = $_itemColumn<int>('transaction_id');
    if ($_column == null) return null;
    final manager = $$TransactionsTableTableManager(
      $_db,
      $_db.transactions,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_transactionIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }
}

class $$GamaeyaRefundsTableFilterComposer
    extends Composer<_$AppDatabase, $GamaeyaRefundsTable> {
  $$GamaeyaRefundsTableFilterComposer({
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

  ColumnFilters<int> get amount => $composableBuilder(
    column: $table.amount,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get refundedAt => $composableBuilder(
    column: $table.refundedAt,
    builder: (column) => ColumnFilters(column),
  );

  $$GamaeyasTableFilterComposer get gamaeyaId {
    final $$GamaeyasTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.gamaeyaId,
      referencedTable: $db.gamaeyas,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$GamaeyasTableFilterComposer(
            $db: $db,
            $table: $db.gamaeyas,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$TransactionsTableFilterComposer get transactionId {
    final $$TransactionsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.transactionId,
      referencedTable: $db.transactions,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$TransactionsTableFilterComposer(
            $db: $db,
            $table: $db.transactions,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$GamaeyaRefundsTableOrderingComposer
    extends Composer<_$AppDatabase, $GamaeyaRefundsTable> {
  $$GamaeyaRefundsTableOrderingComposer({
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

  ColumnOrderings<int> get amount => $composableBuilder(
    column: $table.amount,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get refundedAt => $composableBuilder(
    column: $table.refundedAt,
    builder: (column) => ColumnOrderings(column),
  );

  $$GamaeyasTableOrderingComposer get gamaeyaId {
    final $$GamaeyasTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.gamaeyaId,
      referencedTable: $db.gamaeyas,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$GamaeyasTableOrderingComposer(
            $db: $db,
            $table: $db.gamaeyas,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$TransactionsTableOrderingComposer get transactionId {
    final $$TransactionsTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.transactionId,
      referencedTable: $db.transactions,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$TransactionsTableOrderingComposer(
            $db: $db,
            $table: $db.transactions,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$GamaeyaRefundsTableAnnotationComposer
    extends Composer<_$AppDatabase, $GamaeyaRefundsTable> {
  $$GamaeyaRefundsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<int> get amount =>
      $composableBuilder(column: $table.amount, builder: (column) => column);

  GeneratedColumn<DateTime> get refundedAt => $composableBuilder(
    column: $table.refundedAt,
    builder: (column) => column,
  );

  $$GamaeyasTableAnnotationComposer get gamaeyaId {
    final $$GamaeyasTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.gamaeyaId,
      referencedTable: $db.gamaeyas,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$GamaeyasTableAnnotationComposer(
            $db: $db,
            $table: $db.gamaeyas,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$TransactionsTableAnnotationComposer get transactionId {
    final $$TransactionsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.transactionId,
      referencedTable: $db.transactions,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$TransactionsTableAnnotationComposer(
            $db: $db,
            $table: $db.transactions,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$GamaeyaRefundsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $GamaeyaRefundsTable,
          GamaeyaRefundData,
          $$GamaeyaRefundsTableFilterComposer,
          $$GamaeyaRefundsTableOrderingComposer,
          $$GamaeyaRefundsTableAnnotationComposer,
          $$GamaeyaRefundsTableCreateCompanionBuilder,
          $$GamaeyaRefundsTableUpdateCompanionBuilder,
          (GamaeyaRefundData, $$GamaeyaRefundsTableReferences),
          GamaeyaRefundData,
          PrefetchHooks Function({bool gamaeyaId, bool transactionId})
        > {
  $$GamaeyaRefundsTableTableManager(
    _$AppDatabase db,
    $GamaeyaRefundsTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$GamaeyaRefundsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$GamaeyaRefundsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$GamaeyaRefundsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<int> gamaeyaId = const Value.absent(),
                Value<int> amount = const Value.absent(),
                Value<int?> transactionId = const Value.absent(),
                Value<DateTime> refundedAt = const Value.absent(),
              }) => GamaeyaRefundsCompanion(
                id: id,
                gamaeyaId: gamaeyaId,
                amount: amount,
                transactionId: transactionId,
                refundedAt: refundedAt,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required int gamaeyaId,
                required int amount,
                Value<int?> transactionId = const Value.absent(),
                required DateTime refundedAt,
              }) => GamaeyaRefundsCompanion.insert(
                id: id,
                gamaeyaId: gamaeyaId,
                amount: amount,
                transactionId: transactionId,
                refundedAt: refundedAt,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$GamaeyaRefundsTable, GamaeyaRefundData>(table),
                  $$GamaeyaRefundsTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({gamaeyaId = false, transactionId = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [],
              addJoins:
                  <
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
                    if (gamaeyaId) {
                      state =
                          state.withJoin(
                                currentTable: table,
                                currentColumn: table.gamaeyaId,
                                referencedTable: $$GamaeyaRefundsTableReferences
                                    ._gamaeyaIdTable(db),
                                referencedColumn:
                                    $$GamaeyaRefundsTableReferences
                                        ._gamaeyaIdTable(db)
                                        .id,
                              )
                              as T;
                    }
                    if (transactionId) {
                      state =
                          state.withJoin(
                                currentTable: table,
                                currentColumn: table.transactionId,
                                referencedTable: $$GamaeyaRefundsTableReferences
                                    ._transactionIdTable(db),
                                referencedColumn:
                                    $$GamaeyaRefundsTableReferences
                                        ._transactionIdTable(db)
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

typedef $$GamaeyaRefundsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $GamaeyaRefundsTable,
      GamaeyaRefundData,
      $$GamaeyaRefundsTableFilterComposer,
      $$GamaeyaRefundsTableOrderingComposer,
      $$GamaeyaRefundsTableAnnotationComposer,
      $$GamaeyaRefundsTableCreateCompanionBuilder,
      $$GamaeyaRefundsTableUpdateCompanionBuilder,
      (GamaeyaRefundData, $$GamaeyaRefundsTableReferences),
      GamaeyaRefundData,
      PrefetchHooks Function({bool gamaeyaId, bool transactionId})
    >;

class $AppDatabaseManager {
  final _$AppDatabase _db;
  $AppDatabaseManager(this._db);
  $$CategoriesTableTableManager get categories =>
      $$CategoriesTableTableManager(_db, _db.categories);
  $$TransactionsTableTableManager get transactions =>
      $$TransactionsTableTableManager(_db, _db.transactions);
  $$UserRulesTableTableManager get userRules =>
      $$UserRulesTableTableManager(_db, _db.userRules);
  $$MonthBudgetsTableTableManager get monthBudgets =>
      $$MonthBudgetsTableTableManager(_db, _db.monthBudgets);
  $$GoalsTableTableManager get goals =>
      $$GoalsTableTableManager(_db, _db.goals);
  $$GoalSavingsTableTableManager get goalSavings =>
      $$GoalSavingsTableTableManager(_db, _db.goalSavings);
  $$RemindersTableTableManager get reminders =>
      $$RemindersTableTableManager(_db, _db.reminders);
  $$DebtsTableTableManager get debts =>
      $$DebtsTableTableManager(_db, _db.debts);
  $$DebtPaymentsTableTableManager get debtPayments =>
      $$DebtPaymentsTableTableManager(_db, _db.debtPayments);
  $$ExpectedIncomePlansTableTableManager get expectedIncomePlans =>
      $$ExpectedIncomePlansTableTableManager(_db, _db.expectedIncomePlans);
  $$ExpectedIncomeReceiptsTableTableManager get expectedIncomeReceipts =>
      $$ExpectedIncomeReceiptsTableTableManager(
        _db,
        _db.expectedIncomeReceipts,
      );
  $$ExpectedIncomeReceiptPartsTableTableManager
  get expectedIncomeReceiptParts =>
      $$ExpectedIncomeReceiptPartsTableTableManager(
        _db,
        _db.expectedIncomeReceiptParts,
      );
  $$GamaeyasTableTableManager get gamaeyas =>
      $$GamaeyasTableTableManager(_db, _db.gamaeyas);
  $$GamaeyaPaymentsTableTableManager get gamaeyaPayments =>
      $$GamaeyaPaymentsTableTableManager(_db, _db.gamaeyaPayments);
  $$GamaeyaRefundsTableTableManager get gamaeyaRefunds =>
      $$GamaeyaRefundsTableTableManager(_db, _db.gamaeyaRefunds);
}
