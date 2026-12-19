/* AUTOMATICALLY GENERATED CODE DO NOT MODIFY */
/*   To generate run: "serverpod generate"    */

// ignore_for_file: implementation_imports
// ignore_for_file: library_private_types_in_public_api
// ignore_for_file: non_constant_identifier_names
// ignore_for_file: public_member_api_docs
// ignore_for_file: type_literal_in_constant_pattern
// ignore_for_file: use_super_parameters
// ignore_for_file: invalid_use_of_internal_member

// ignore_for_file: no_leading_underscores_for_library_prefixes
import 'dart:async' as _ida;
import 'package:serverpod/serverpod.dart' as _is;

/// What people call an object in their own district.
abstract class DialectWord
    implements _is.TableRow<int?>, _is.ProtocolSerialization {
  DialectWord._({
    this.id,
    required this.ownerId,
    required this.label,
    required this.lang,
    required this.word,
    required this.district,
  });

  factory DialectWord({
    int? id,
    required _is.UuidValue ownerId,
    required String label,
    required String lang,
    required String word,
    required String district,
  }) = _DialectWordImpl;

  factory DialectWord.fromJson(Map<String, dynamic> jsonSerialization) {
    return DialectWord(
      id: jsonSerialization['id'] as int?,
      ownerId: _is.UuidValueJsonExtension.fromJson(
        jsonSerialization['ownerId'],
      ),
      label: jsonSerialization['label'] as String,
      lang: jsonSerialization['lang'] as String,
      word: jsonSerialization['word'] as String,
      district: jsonSerialization['district'] as String,
    );
  }

  static final t = DialectWordTable();

  static const db = DialectWordRepository._();

  @override
  int? id;

  _is.UuidValue ownerId;

  String label;

  String lang;

  String word;

  String district;

  @override
  _is.Table<int?> get table => t;

  /// Returns a shallow copy of this [DialectWord]
  /// with some or all fields replaced by the given arguments.
  @_is.useResult
  DialectWord copyWith({
    int? id,
    _is.UuidValue? ownerId,
    String? label,
    String? lang,
    String? word,
    String? district,
  });
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'DialectWord',
      if (id != null) 'id': id,
      'ownerId': ownerId.toJson(),
      'label': label,
      'lang': lang,
      'word': word,
      'district': district,
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {};
  }

  static DialectWordInclude include() {
    return DialectWordInclude._();
  }

  static DialectWordIncludeList includeList({
    _is.WhereExpressionBuilder<DialectWordTable>? where,
    int? limit,
    int? offset,
    _is.OrderByBuilder<DialectWordTable>? orderBy,
    _is.OrderByListBuilder<DialectWordTable>? orderByList,
    DialectWordInclude? include,
  }) {
    return DialectWordIncludeList._(
      where: where,
      limit: limit,
      offset: offset,
      orderBy: orderBy?.call(DialectWord.t),
      orderByList: orderByList?.call(DialectWord.t),
      include: include,
    );
  }

  @override
  String toString() {
    return _is.SerializationManager.encode(this);
  }
}

class _Undefined {}

class _DialectWordImpl extends DialectWord {
  _DialectWordImpl({
    int? id,
    required _is.UuidValue ownerId,
    required String label,
    required String lang,
    required String word,
    required String district,
  }) : super._(
         id: id,
         ownerId: ownerId,
         label: label,
         lang: lang,
         word: word,
         district: district,
       );

  /// Returns a shallow copy of this [DialectWord]
  /// with some or all fields replaced by the given arguments.
  @_is.useResult
  @override
  DialectWord copyWith({
    Object? id = _Undefined,
    _is.UuidValue? ownerId,
    String? label,
    String? lang,
    String? word,
    String? district,
  }) {
    return DialectWord(
      id: id is int? ? id : this.id,
      ownerId: ownerId ?? this.ownerId,
      label: label ?? this.label,
      lang: lang ?? this.lang,
      word: word ?? this.word,
      district: district ?? this.district,
    );
  }
}

class DialectWordUpdateTable extends _is.UpdateTable<DialectWordTable> {
  DialectWordUpdateTable(super.table);

  _is.ColumnValue<_is.UuidValue, _is.UuidValue> ownerId(_is.UuidValue value) =>
      _is.ColumnValue(
        table.ownerId,
        value,
      );

  _is.ColumnValue<String, String> label(String value) => _is.ColumnValue(
    table.label,
    value,
  );

  _is.ColumnValue<String, String> lang(String value) => _is.ColumnValue(
    table.lang,
    value,
  );

  _is.ColumnValue<String, String> word(String value) => _is.ColumnValue(
    table.word,
    value,
  );

  _is.ColumnValue<String, String> district(String value) => _is.ColumnValue(
    table.district,
    value,
  );
}

class DialectWordTable extends _is.Table<int?> {
  DialectWordTable({super.tableRelation}) : super(tableName: 'dialect_word') {
    updateTable = DialectWordUpdateTable(this);
    ownerId = _is.ColumnUuid(
      'ownerId',
      this,
    );
    label = _is.ColumnString(
      'label',
      this,
    );
    lang = _is.ColumnString(
      'lang',
      this,
    );
    word = _is.ColumnString(
      'word',
      this,
    );
    district = _is.ColumnString(
      'district',
      this,
    );
  }

  late final DialectWordUpdateTable updateTable;

  late final _is.ColumnUuid ownerId;

  late final _is.ColumnString label;

  late final _is.ColumnString lang;

  late final _is.ColumnString word;

  late final _is.ColumnString district;

  @override
  List<_is.Column> get columns => [
    id,
    ownerId,
    label,
    lang,
    word,
    district,
  ];
}

class DialectWordInclude extends _is.IncludeObject {
  DialectWordInclude._();

  @override
  Map<String, _is.Include?> get includes => {};

  @override
  _is.Table<int?> get table => DialectWord.t;
}

class DialectWordIncludeList extends _is.IncludeList {
  DialectWordIncludeList._({
    _is.WhereExpressionBuilder<DialectWordTable>? where,
    super.limit,
    super.offset,
    super.orderBy,
    super.orderByList,
    super.include,
  }) {
    super.where = where?.call(DialectWord.t);
  }

  @override
  Map<String, _is.Include?> get includes => include?.includes ?? {};

  @override
  _is.Table<int?> get table => DialectWord.t;
}

class DialectWordRepository {
  const DialectWordRepository._();

  /// Returns a list of [DialectWord]s matching the given query parameters.
  ///
  /// Use [where] to specify which items to include in the return value.
  /// If none is specified, all items will be returned.
  ///
  /// To specify the order of the items use [orderBy] or [orderByList]
  /// when sorting by multiple columns.
  ///
  /// The maximum number of items can be set by [limit]. If no limit is set,
  /// all items matching the query will be returned.
  ///
  /// [offset] defines how many items to skip, after which [limit] (or all)
  /// items are read from the database.
  ///
  /// ```dart
  /// var persons = await Persons.db.find(
  ///   session,
  ///   where: (t) => t.lastName.equals('Jones'),
  ///   orderBy: (t) => t.firstName,
  ///   limit: 100,
  /// );
  /// ```
  Future<List<DialectWord>> find(
    _is.DatabaseSession session, {
    _is.WhereExpressionBuilder<DialectWordTable>? where,
    int? limit,
    int? offset,
    _is.OrderByBuilder<DialectWordTable>? orderBy,
    _is.OrderByListBuilder<DialectWordTable>? orderByList,
    _is.Transaction? transaction,
    _is.LockMode? lockMode,
    _is.LockBehavior? lockBehavior,
  }) async {
    return session.db.find<DialectWord>(
      where: where?.call(DialectWord.t),
      orderBy: orderBy?.call(DialectWord.t),
      orderByList: orderByList?.call(DialectWord.t),
      limit: limit,
      offset: offset,
      transaction: transaction,
      lockMode: lockMode,
      lockBehavior: lockBehavior,
    );
  }

  /// Emits [DialectWord]s matching the given query parameters every time the
  /// source tables are modified.
  ///
  /// Use [where] to specify which items to include in the return value.
  /// If none is specified, all items will be returned.
  ///
  /// To specify the order of the items use [orderBy] or [orderByList]
  /// when sorting by multiple columns.
  ///
  /// The maximum number of items can be set by [limit]. If no limit is set,
  /// all items matching the query will be returned.
  ///
  /// [offset] defines how many items to skip, after which [limit] (or all)
  /// items are read from the database.
  ///
  /// Use [throttle] to specify the minimum interval between queries. It can
  /// also be set to `null`, in which case the stream will only be throttled
  /// when its subscription is paused.
  ///
  /// Source tables are collected from the queried table, [where], [orderBy],
  /// [orderByList], and the [include] graph. [alsoTriggerOnTables] is added
  /// to that set. Pass [Table] instances such as `DialectWord.t`.
  ///
  /// Raw [Expression] SQL is not inspected. Tables referenced only in raw
  /// SQL must be passed via [alsoTriggerOnTables].
  ///
  /// The stream always reads committed state and never joins an ambient
  /// [Transaction]. Emissions for a write fire after that write commits.
  ///
  /// Currently only supported on SQLite. Calling this method on PostgreSQL
  /// throws an [UnsupportedError].
  ///
  /// ```dart
  /// var subscription = Persons.db.watch(
  ///   session,
  ///   where: (t) => t.lastName.equals('Jones'),
  ///   orderBy: (t) => t.firstName,
  ///   limit: 100,
  /// ).listen((persons) {
  ///   // Handle the latest matching rows.
  /// });
  /// ```
  _ida.Stream<List<DialectWord>> watch(
    _is.DatabaseSession session, {
    _is.WhereExpressionBuilder<DialectWordTable>? where,
    int? limit,
    int? offset,
    _is.OrderByBuilder<DialectWordTable>? orderBy,
    _is.OrderByListBuilder<DialectWordTable>? orderByList,
    Duration? throttle = const Duration(milliseconds: 30),
    Iterable<_is.Table>? alsoTriggerOnTables,
  }) {
    return session.db.watch<DialectWord>(
      where: where?.call(DialectWord.t),
      orderBy: orderBy?.call(DialectWord.t),
      orderByList: orderByList?.call(DialectWord.t),
      limit: limit,
      offset: offset,
      throttle: throttle,
      alsoTriggerOnTables: alsoTriggerOnTables,
    );
  }

  /// Returns the first matching [DialectWord] matching the given query parameters.
  ///
  /// Use [where] to specify which items to include in the return value.
  /// If none is specified, all items will be returned.
  ///
  /// To specify the order use [orderBy] or [orderByList]
  /// when sorting by multiple columns.
  ///
  /// [offset] defines how many items to skip, after which the next one will be picked.
  ///
  /// ```dart
  /// var youngestPerson = await Persons.db.findFirstRow(
  ///   session,
  ///   where: (t) => t.lastName.equals('Jones'),
  ///   orderBy: (t) => t.age,
  /// );
  /// ```
  Future<DialectWord?> findFirstRow(
    _is.DatabaseSession session, {
    _is.WhereExpressionBuilder<DialectWordTable>? where,
    int? offset,
    _is.OrderByBuilder<DialectWordTable>? orderBy,
    _is.OrderByListBuilder<DialectWordTable>? orderByList,
    _is.Transaction? transaction,
    _is.LockMode? lockMode,
    _is.LockBehavior? lockBehavior,
  }) async {
    return session.db.findFirstRow<DialectWord>(
      where: where?.call(DialectWord.t),
      orderBy: orderBy?.call(DialectWord.t),
      orderByList: orderByList?.call(DialectWord.t),
      offset: offset,
      transaction: transaction,
      lockMode: lockMode,
      lockBehavior: lockBehavior,
    );
  }

  /// Finds a single [DialectWord] by its [id] or null if no such row exists.
  Future<DialectWord?> findById(
    _is.DatabaseSession session,
    int id, {
    _is.Transaction? transaction,
    _is.LockMode? lockMode,
    _is.LockBehavior? lockBehavior,
  }) async {
    return session.db.findById<DialectWord>(
      id,
      transaction: transaction,
      lockMode: lockMode,
      lockBehavior: lockBehavior,
    );
  }

  /// Inserts all [DialectWord]s in the list and returns the inserted rows.
  ///
  /// The returned [DialectWord]s will have their `id` fields set.
  ///
  /// This is an atomic operation, meaning that if one of the rows fails to
  /// insert, none of the rows will be inserted.
  ///
  /// If [ignoreConflicts] is set to `true`, rows that conflict with existing
  /// rows are silently skipped, and only the successfully inserted rows are
  /// returned.
  ///
  /// If [noReturn] is set to `true`, the inserted rows are not read back from
  /// the database and an empty list is returned. This avoids the overhead of
  /// transferring and deserializing the rows when the result is not needed.
  Future<List<DialectWord>> insert(
    _is.DatabaseSession session,
    List<DialectWord> rows, {
    _is.Transaction? transaction,
    bool ignoreConflicts = false,
    bool noReturn = false,
  }) async {
    return session.db.insert<DialectWord>(
      rows,
      transaction: transaction,
      ignoreConflicts: ignoreConflicts,
      noReturn: noReturn,
    );
  }

  /// Inserts a single [DialectWord] and returns the inserted row.
  ///
  /// The returned [DialectWord] will have its `id` field set.
  Future<DialectWord> insertRow(
    _is.DatabaseSession session,
    DialectWord row, {
    _is.Transaction? transaction,
  }) async {
    return session.db.insertRow<DialectWord>(
      row,
      transaction: transaction,
    );
  }

  /// Upserts all [DialectWord]s in the list and returns the resulting rows.
  ///
  /// If a row conflicts on the given [conflictColumns], the existing row is
  /// updated with the new values. Otherwise, a new row is inserted.
  ///
  /// If [updateColumns] is provided, only those columns will be updated on
  /// conflict. If null, all non-conflict, non-id columns are updated.
  ///
  /// If [updateWhere] is provided, the update only applies to rows matching the
  /// given expression. Conflicting rows that don't match are skipped and not
  /// returned, so the resulting list may be shorter than [rows].
  ///
  /// The returned [DialectWord]s will have their `id` fields set.
  ///
  /// This is an atomic operation, meaning that if one of the rows fails,
  /// none of the rows will be affected.
  ///
  /// If [noReturn] is set to `true`, the resulting rows are not read back from
  /// the database and an empty list is returned. This avoids the overhead of
  /// transferring and deserializing the rows when the result is not needed.
  Future<List<DialectWord>> upsert(
    _is.DatabaseSession session,
    List<DialectWord> rows, {
    required _is.ColumnSelections<DialectWordTable> conflictColumns,
    _is.ColumnSelections<DialectWordTable>? updateColumns,
    _is.WhereExpressionBuilder<DialectWordTable>? updateWhere,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.upsert<DialectWord>(
      rows,
      conflictColumns: conflictColumns(DialectWord.t),
      updateColumns: updateColumns?.call(DialectWord.t),
      updateWhere: updateWhere?.call(DialectWord.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Upserts a single [DialectWord] and returns the resulting row.
  ///
  /// If the row conflicts on the given [conflictColumns], the existing row is
  /// updated. Otherwise, a new row is inserted.
  ///
  /// If [updateColumns] is provided, only those columns will be updated on
  /// conflict. If null, all non-conflict, non-id columns are updated.
  ///
  /// If [updateWhere] is provided, the update only applies when the existing
  /// row matches the expression. Returns `null` if no row was affected — for
  /// example when [updateWhere] does not match the conflicting row.
  ///
  /// The returned [DialectWord] will have its `id` field set.
  Future<DialectWord?> upsertRow(
    _is.DatabaseSession session,
    DialectWord row, {
    required _is.ColumnSelections<DialectWordTable> conflictColumns,
    _is.ColumnSelections<DialectWordTable>? updateColumns,
    _is.WhereExpressionBuilder<DialectWordTable>? updateWhere,
    _is.Transaction? transaction,
  }) async {
    return session.db.upsertRow<DialectWord>(
      row,
      conflictColumns: conflictColumns(DialectWord.t),
      updateColumns: updateColumns?.call(DialectWord.t),
      updateWhere: updateWhere?.call(DialectWord.t),
      transaction: transaction,
    );
  }

  /// Updates all [DialectWord]s in the list and returns the updated rows. If
  /// [columns] is provided, only those columns will be updated. Defaults to
  /// all columns.
  /// This is an atomic operation, meaning that if one of the rows fails to
  /// update, none of the rows will be updated.
  ///
  /// If [noReturn] is set to `true`, the updated rows are not read back from
  /// the database and an empty list is returned. This avoids the overhead of
  /// transferring and deserializing the rows when the result is not needed.
  Future<List<DialectWord>> update(
    _is.DatabaseSession session,
    List<DialectWord> rows, {
    _is.ColumnSelections<DialectWordTable>? columns,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.update<DialectWord>(
      rows,
      columns: columns?.call(DialectWord.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Updates a single [DialectWord]. The row needs to have its id set.
  /// Optionally, a list of [columns] can be provided to only update those
  /// columns. Defaults to all columns.
  Future<DialectWord> updateRow(
    _is.DatabaseSession session,
    DialectWord row, {
    _is.ColumnSelections<DialectWordTable>? columns,
    _is.Transaction? transaction,
  }) async {
    return session.db.updateRow<DialectWord>(
      row,
      columns: columns?.call(DialectWord.t),
      transaction: transaction,
    );
  }

  /// Updates a single [DialectWord] by its [id] with the specified [columnValues].
  /// Returns the updated row or null if no row with the given id exists.
  Future<DialectWord?> updateById(
    _is.DatabaseSession session,
    int id, {
    required _is.ColumnValueListBuilder<DialectWordUpdateTable> columnValues,
    _is.Transaction? transaction,
  }) async {
    return session.db.updateById<DialectWord>(
      id,
      columnValues: columnValues(DialectWord.t.updateTable),
      transaction: transaction,
    );
  }

  /// Updates all [DialectWord]s matching the [where] expression with the specified [columnValues].
  /// Returns the list of updated rows.
  ///
  /// If [noReturn] is set to `true`, the updated rows are not read back from
  /// the database and an empty list is returned. This avoids the overhead of
  /// transferring and deserializing the rows when the result is not needed.
  Future<List<DialectWord>> updateWhere(
    _is.DatabaseSession session, {
    required _is.ColumnValueListBuilder<DialectWordUpdateTable> columnValues,
    required _is.WhereExpressionBuilder<DialectWordTable> where,
    int? limit,
    int? offset,
    _is.OrderByBuilder<DialectWordTable>? orderBy,
    _is.OrderByListBuilder<DialectWordTable>? orderByList,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.updateWhere<DialectWord>(
      columnValues: columnValues(DialectWord.t.updateTable),
      where: where(DialectWord.t),
      limit: limit,
      offset: offset,
      orderBy: orderBy?.call(DialectWord.t),
      orderByList: orderByList?.call(DialectWord.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Deletes all [DialectWord]s in the list and returns the deleted rows.
  ///
  /// To specify the order of the returned rows use [orderBy] or [orderByList]
  /// when sorting by multiple columns.
  ///
  /// This is an atomic operation, meaning that if one of the rows fail to
  /// be deleted, none of the rows will be deleted.
  ///
  /// If [noReturn] is set to `true`, the deleted rows are not read back from
  /// the database and an empty list is returned. This avoids the overhead of
  /// transferring and deserializing the rows when the result is not needed.
  Future<List<DialectWord>> delete(
    _is.DatabaseSession session,
    List<DialectWord> rows, {
    _is.OrderByBuilder<DialectWordTable>? orderBy,
    _is.OrderByListBuilder<DialectWordTable>? orderByList,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.delete<DialectWord>(
      rows,
      orderBy: orderBy?.call(DialectWord.t),
      orderByList: orderByList?.call(DialectWord.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Deletes a single [DialectWord].
  Future<DialectWord> deleteRow(
    _is.DatabaseSession session,
    DialectWord row, {
    _is.Transaction? transaction,
  }) async {
    return session.db.deleteRow<DialectWord>(
      row,
      transaction: transaction,
    );
  }

  /// Deletes all rows matching the [where] expression.
  ///
  /// To specify the order of the returned rows use [orderBy] or [orderByList]
  /// when sorting by multiple columns.
  ///
  /// If [noReturn] is set to `true`, the deleted rows are not read back from
  /// the database and an empty list is returned. This avoids the overhead of
  /// transferring and deserializing the rows when the result is not needed.
  Future<List<DialectWord>> deleteWhere(
    _is.DatabaseSession session, {
    required _is.WhereExpressionBuilder<DialectWordTable> where,
    _is.OrderByBuilder<DialectWordTable>? orderBy,
    _is.OrderByListBuilder<DialectWordTable>? orderByList,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.deleteWhere<DialectWord>(
      where: where(DialectWord.t),
      orderBy: orderBy?.call(DialectWord.t),
      orderByList: orderByList?.call(DialectWord.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Counts the number of rows matching the [where] expression. If omitted,
  /// will return the count of all rows in the table.
  Future<int> count(
    _is.DatabaseSession session, {
    _is.WhereExpressionBuilder<DialectWordTable>? where,
    int? limit,
    _is.Transaction? transaction,
  }) async {
    return session.db.count<DialectWord>(
      where: where?.call(DialectWord.t),
      limit: limit,
      transaction: transaction,
    );
  }

  /// Acquires row-level locks on [DialectWord] rows matching the [where] expression.
  Future<void> lockRows(
    _is.DatabaseSession session, {
    required _is.WhereExpressionBuilder<DialectWordTable> where,
    required _is.LockMode lockMode,
    required _is.Transaction transaction,
    _is.LockBehavior lockBehavior = _is.LockBehavior.wait,
  }) async {
    return session.db.lockRows<DialectWord>(
      where: where(DialectWord.t),
      lockMode: lockMode,
      lockBehavior: lockBehavior,
      transaction: transaction,
    );
  }
}
