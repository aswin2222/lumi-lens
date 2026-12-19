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

/// An object someone scanned and kept in their word journal.
abstract class Find implements _is.TableRow<int?>, _is.ProtocolSerialization {
  Find._({
    this.id,
    required this.ownerId,
    required this.clientId,
    required this.room,
    required this.label,
    required this.word,
    required this.lang,
    required this.photoPath,
    required this.createdAt,
  });

  factory Find({
    int? id,
    required _is.UuidValue ownerId,
    required _is.UuidValue clientId,
    required String room,
    required String label,
    required String word,
    required String lang,
    required String photoPath,
    required DateTime createdAt,
  }) = _FindImpl;

  factory Find.fromJson(Map<String, dynamic> jsonSerialization) {
    return Find(
      id: jsonSerialization['id'] as int?,
      ownerId: _is.UuidValueJsonExtension.fromJson(
        jsonSerialization['ownerId'],
      ),
      clientId: _is.UuidValueJsonExtension.fromJson(
        jsonSerialization['clientId'],
      ),
      room: jsonSerialization['room'] as String,
      label: jsonSerialization['label'] as String,
      word: jsonSerialization['word'] as String,
      lang: jsonSerialization['lang'] as String,
      photoPath: jsonSerialization['photoPath'] as String,
      createdAt: _is.DateTimeJsonExtension.fromJson(
        jsonSerialization['createdAt'],
      ),
    );
  }

  static final t = FindTable();

  static const db = FindRepository._();

  @override
  int? id;

  _is.UuidValue ownerId;

  /// Made on the phone, so sending the same find twice saves it once.
  _is.UuidValue clientId;

  String room;

  String label;

  String word;

  String lang;

  String photoPath;

  DateTime createdAt;

  @override
  _is.Table<int?> get table => t;

  /// Returns a shallow copy of this [Find]
  /// with some or all fields replaced by the given arguments.
  @_is.useResult
  Find copyWith({
    int? id,
    _is.UuidValue? ownerId,
    _is.UuidValue? clientId,
    String? room,
    String? label,
    String? word,
    String? lang,
    String? photoPath,
    DateTime? createdAt,
  });
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'Find',
      if (id != null) 'id': id,
      'ownerId': ownerId.toJson(),
      'clientId': clientId.toJson(),
      'room': room,
      'label': label,
      'word': word,
      'lang': lang,
      'photoPath': photoPath,
      'createdAt': createdAt.toJson(),
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {};
  }

  static FindInclude include() {
    return FindInclude._();
  }

  static FindIncludeList includeList({
    _is.WhereExpressionBuilder<FindTable>? where,
    int? limit,
    int? offset,
    _is.OrderByBuilder<FindTable>? orderBy,
    _is.OrderByListBuilder<FindTable>? orderByList,
    FindInclude? include,
  }) {
    return FindIncludeList._(
      where: where,
      limit: limit,
      offset: offset,
      orderBy: orderBy?.call(Find.t),
      orderByList: orderByList?.call(Find.t),
      include: include,
    );
  }

  @override
  String toString() {
    return _is.SerializationManager.encode(this);
  }
}

class _Undefined {}

class _FindImpl extends Find {
  _FindImpl({
    int? id,
    required _is.UuidValue ownerId,
    required _is.UuidValue clientId,
    required String room,
    required String label,
    required String word,
    required String lang,
    required String photoPath,
    required DateTime createdAt,
  }) : super._(
         id: id,
         ownerId: ownerId,
         clientId: clientId,
         room: room,
         label: label,
         word: word,
         lang: lang,
         photoPath: photoPath,
         createdAt: createdAt,
       );

  /// Returns a shallow copy of this [Find]
  /// with some or all fields replaced by the given arguments.
  @_is.useResult
  @override
  Find copyWith({
    Object? id = _Undefined,
    _is.UuidValue? ownerId,
    _is.UuidValue? clientId,
    String? room,
    String? label,
    String? word,
    String? lang,
    String? photoPath,
    DateTime? createdAt,
  }) {
    return Find(
      id: id is int? ? id : this.id,
      ownerId: ownerId ?? this.ownerId,
      clientId: clientId ?? this.clientId,
      room: room ?? this.room,
      label: label ?? this.label,
      word: word ?? this.word,
      lang: lang ?? this.lang,
      photoPath: photoPath ?? this.photoPath,
      createdAt: createdAt ?? this.createdAt,
    );
  }
}

class FindUpdateTable extends _is.UpdateTable<FindTable> {
  FindUpdateTable(super.table);

  _is.ColumnValue<_is.UuidValue, _is.UuidValue> ownerId(_is.UuidValue value) =>
      _is.ColumnValue(
        table.ownerId,
        value,
      );

  _is.ColumnValue<_is.UuidValue, _is.UuidValue> clientId(_is.UuidValue value) =>
      _is.ColumnValue(
        table.clientId,
        value,
      );

  _is.ColumnValue<String, String> room(String value) => _is.ColumnValue(
    table.room,
    value,
  );

  _is.ColumnValue<String, String> label(String value) => _is.ColumnValue(
    table.label,
    value,
  );

  _is.ColumnValue<String, String> word(String value) => _is.ColumnValue(
    table.word,
    value,
  );

  _is.ColumnValue<String, String> lang(String value) => _is.ColumnValue(
    table.lang,
    value,
  );

  _is.ColumnValue<String, String> photoPath(String value) => _is.ColumnValue(
    table.photoPath,
    value,
  );

  _is.ColumnValue<DateTime, DateTime> createdAt(DateTime value) =>
      _is.ColumnValue(
        table.createdAt,
        value,
      );
}

class FindTable extends _is.Table<int?> {
  FindTable({super.tableRelation}) : super(tableName: 'find') {
    updateTable = FindUpdateTable(this);
    ownerId = _is.ColumnUuid(
      'ownerId',
      this,
    );
    clientId = _is.ColumnUuid(
      'clientId',
      this,
    );
    room = _is.ColumnString(
      'room',
      this,
    );
    label = _is.ColumnString(
      'label',
      this,
    );
    word = _is.ColumnString(
      'word',
      this,
    );
    lang = _is.ColumnString(
      'lang',
      this,
    );
    photoPath = _is.ColumnString(
      'photoPath',
      this,
    );
    createdAt = _is.ColumnDateTime(
      'createdAt',
      this,
    );
  }

  late final FindUpdateTable updateTable;

  late final _is.ColumnUuid ownerId;

  /// Made on the phone, so sending the same find twice saves it once.
  late final _is.ColumnUuid clientId;

  late final _is.ColumnString room;

  late final _is.ColumnString label;

  late final _is.ColumnString word;

  late final _is.ColumnString lang;

  late final _is.ColumnString photoPath;

  late final _is.ColumnDateTime createdAt;

  @override
  List<_is.Column> get columns => [
    id,
    ownerId,
    clientId,
    room,
    label,
    word,
    lang,
    photoPath,
    createdAt,
  ];
}

class FindInclude extends _is.IncludeObject {
  FindInclude._();

  @override
  Map<String, _is.Include?> get includes => {};

  @override
  _is.Table<int?> get table => Find.t;
}

class FindIncludeList extends _is.IncludeList {
  FindIncludeList._({
    _is.WhereExpressionBuilder<FindTable>? where,
    super.limit,
    super.offset,
    super.orderBy,
    super.orderByList,
    super.include,
  }) {
    super.where = where?.call(Find.t);
  }

  @override
  Map<String, _is.Include?> get includes => include?.includes ?? {};

  @override
  _is.Table<int?> get table => Find.t;
}

class FindRepository {
  const FindRepository._();

  /// Returns a list of [Find]s matching the given query parameters.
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
  Future<List<Find>> find(
    _is.DatabaseSession session, {
    _is.WhereExpressionBuilder<FindTable>? where,
    int? limit,
    int? offset,
    _is.OrderByBuilder<FindTable>? orderBy,
    _is.OrderByListBuilder<FindTable>? orderByList,
    _is.Transaction? transaction,
    _is.LockMode? lockMode,
    _is.LockBehavior? lockBehavior,
  }) async {
    return session.db.find<Find>(
      where: where?.call(Find.t),
      orderBy: orderBy?.call(Find.t),
      orderByList: orderByList?.call(Find.t),
      limit: limit,
      offset: offset,
      transaction: transaction,
      lockMode: lockMode,
      lockBehavior: lockBehavior,
    );
  }

  /// Emits [Find]s matching the given query parameters every time the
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
  /// to that set. Pass [Table] instances such as `Find.t`.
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
  _ida.Stream<List<Find>> watch(
    _is.DatabaseSession session, {
    _is.WhereExpressionBuilder<FindTable>? where,
    int? limit,
    int? offset,
    _is.OrderByBuilder<FindTable>? orderBy,
    _is.OrderByListBuilder<FindTable>? orderByList,
    Duration? throttle = const Duration(milliseconds: 30),
    Iterable<_is.Table>? alsoTriggerOnTables,
  }) {
    return session.db.watch<Find>(
      where: where?.call(Find.t),
      orderBy: orderBy?.call(Find.t),
      orderByList: orderByList?.call(Find.t),
      limit: limit,
      offset: offset,
      throttle: throttle,
      alsoTriggerOnTables: alsoTriggerOnTables,
    );
  }

  /// Returns the first matching [Find] matching the given query parameters.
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
  Future<Find?> findFirstRow(
    _is.DatabaseSession session, {
    _is.WhereExpressionBuilder<FindTable>? where,
    int? offset,
    _is.OrderByBuilder<FindTable>? orderBy,
    _is.OrderByListBuilder<FindTable>? orderByList,
    _is.Transaction? transaction,
    _is.LockMode? lockMode,
    _is.LockBehavior? lockBehavior,
  }) async {
    return session.db.findFirstRow<Find>(
      where: where?.call(Find.t),
      orderBy: orderBy?.call(Find.t),
      orderByList: orderByList?.call(Find.t),
      offset: offset,
      transaction: transaction,
      lockMode: lockMode,
      lockBehavior: lockBehavior,
    );
  }

  /// Finds a single [Find] by its [id] or null if no such row exists.
  Future<Find?> findById(
    _is.DatabaseSession session,
    int id, {
    _is.Transaction? transaction,
    _is.LockMode? lockMode,
    _is.LockBehavior? lockBehavior,
  }) async {
    return session.db.findById<Find>(
      id,
      transaction: transaction,
      lockMode: lockMode,
      lockBehavior: lockBehavior,
    );
  }

  /// Inserts all [Find]s in the list and returns the inserted rows.
  ///
  /// The returned [Find]s will have their `id` fields set.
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
  Future<List<Find>> insert(
    _is.DatabaseSession session,
    List<Find> rows, {
    _is.Transaction? transaction,
    bool ignoreConflicts = false,
    bool noReturn = false,
  }) async {
    return session.db.insert<Find>(
      rows,
      transaction: transaction,
      ignoreConflicts: ignoreConflicts,
      noReturn: noReturn,
    );
  }

  /// Inserts a single [Find] and returns the inserted row.
  ///
  /// The returned [Find] will have its `id` field set.
  Future<Find> insertRow(
    _is.DatabaseSession session,
    Find row, {
    _is.Transaction? transaction,
  }) async {
    return session.db.insertRow<Find>(
      row,
      transaction: transaction,
    );
  }

  /// Upserts all [Find]s in the list and returns the resulting rows.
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
  /// The returned [Find]s will have their `id` fields set.
  ///
  /// This is an atomic operation, meaning that if one of the rows fails,
  /// none of the rows will be affected.
  ///
  /// If [noReturn] is set to `true`, the resulting rows are not read back from
  /// the database and an empty list is returned. This avoids the overhead of
  /// transferring and deserializing the rows when the result is not needed.
  Future<List<Find>> upsert(
    _is.DatabaseSession session,
    List<Find> rows, {
    required _is.ColumnSelections<FindTable> conflictColumns,
    _is.ColumnSelections<FindTable>? updateColumns,
    _is.WhereExpressionBuilder<FindTable>? updateWhere,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.upsert<Find>(
      rows,
      conflictColumns: conflictColumns(Find.t),
      updateColumns: updateColumns?.call(Find.t),
      updateWhere: updateWhere?.call(Find.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Upserts a single [Find] and returns the resulting row.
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
  /// The returned [Find] will have its `id` field set.
  Future<Find?> upsertRow(
    _is.DatabaseSession session,
    Find row, {
    required _is.ColumnSelections<FindTable> conflictColumns,
    _is.ColumnSelections<FindTable>? updateColumns,
    _is.WhereExpressionBuilder<FindTable>? updateWhere,
    _is.Transaction? transaction,
  }) async {
    return session.db.upsertRow<Find>(
      row,
      conflictColumns: conflictColumns(Find.t),
      updateColumns: updateColumns?.call(Find.t),
      updateWhere: updateWhere?.call(Find.t),
      transaction: transaction,
    );
  }

  /// Updates all [Find]s in the list and returns the updated rows. If
  /// [columns] is provided, only those columns will be updated. Defaults to
  /// all columns.
  /// This is an atomic operation, meaning that if one of the rows fails to
  /// update, none of the rows will be updated.
  ///
  /// If [noReturn] is set to `true`, the updated rows are not read back from
  /// the database and an empty list is returned. This avoids the overhead of
  /// transferring and deserializing the rows when the result is not needed.
  Future<List<Find>> update(
    _is.DatabaseSession session,
    List<Find> rows, {
    _is.ColumnSelections<FindTable>? columns,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.update<Find>(
      rows,
      columns: columns?.call(Find.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Updates a single [Find]. The row needs to have its id set.
  /// Optionally, a list of [columns] can be provided to only update those
  /// columns. Defaults to all columns.
  Future<Find> updateRow(
    _is.DatabaseSession session,
    Find row, {
    _is.ColumnSelections<FindTable>? columns,
    _is.Transaction? transaction,
  }) async {
    return session.db.updateRow<Find>(
      row,
      columns: columns?.call(Find.t),
      transaction: transaction,
    );
  }

  /// Updates a single [Find] by its [id] with the specified [columnValues].
  /// Returns the updated row or null if no row with the given id exists.
  Future<Find?> updateById(
    _is.DatabaseSession session,
    int id, {
    required _is.ColumnValueListBuilder<FindUpdateTable> columnValues,
    _is.Transaction? transaction,
  }) async {
    return session.db.updateById<Find>(
      id,
      columnValues: columnValues(Find.t.updateTable),
      transaction: transaction,
    );
  }

  /// Updates all [Find]s matching the [where] expression with the specified [columnValues].
  /// Returns the list of updated rows.
  ///
  /// If [noReturn] is set to `true`, the updated rows are not read back from
  /// the database and an empty list is returned. This avoids the overhead of
  /// transferring and deserializing the rows when the result is not needed.
  Future<List<Find>> updateWhere(
    _is.DatabaseSession session, {
    required _is.ColumnValueListBuilder<FindUpdateTable> columnValues,
    required _is.WhereExpressionBuilder<FindTable> where,
    int? limit,
    int? offset,
    _is.OrderByBuilder<FindTable>? orderBy,
    _is.OrderByListBuilder<FindTable>? orderByList,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.updateWhere<Find>(
      columnValues: columnValues(Find.t.updateTable),
      where: where(Find.t),
      limit: limit,
      offset: offset,
      orderBy: orderBy?.call(Find.t),
      orderByList: orderByList?.call(Find.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Deletes all [Find]s in the list and returns the deleted rows.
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
  Future<List<Find>> delete(
    _is.DatabaseSession session,
    List<Find> rows, {
    _is.OrderByBuilder<FindTable>? orderBy,
    _is.OrderByListBuilder<FindTable>? orderByList,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.delete<Find>(
      rows,
      orderBy: orderBy?.call(Find.t),
      orderByList: orderByList?.call(Find.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Deletes a single [Find].
  Future<Find> deleteRow(
    _is.DatabaseSession session,
    Find row, {
    _is.Transaction? transaction,
  }) async {
    return session.db.deleteRow<Find>(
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
  Future<List<Find>> deleteWhere(
    _is.DatabaseSession session, {
    required _is.WhereExpressionBuilder<FindTable> where,
    _is.OrderByBuilder<FindTable>? orderBy,
    _is.OrderByListBuilder<FindTable>? orderByList,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.deleteWhere<Find>(
      where: where(Find.t),
      orderBy: orderBy?.call(Find.t),
      orderByList: orderByList?.call(Find.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Counts the number of rows matching the [where] expression. If omitted,
  /// will return the count of all rows in the table.
  Future<int> count(
    _is.DatabaseSession session, {
    _is.WhereExpressionBuilder<FindTable>? where,
    int? limit,
    _is.Transaction? transaction,
  }) async {
    return session.db.count<Find>(
      where: where?.call(Find.t),
      limit: limit,
      transaction: transaction,
    );
  }

  /// Acquires row-level locks on [Find] rows matching the [where] expression.
  Future<void> lockRows(
    _is.DatabaseSession session, {
    required _is.WhereExpressionBuilder<FindTable> where,
    required _is.LockMode lockMode,
    required _is.Transaction transaction,
    _is.LockBehavior lockBehavior = _is.LockBehavior.wait,
  }) async {
    return session.db.lockRows<Find>(
      where: where(Find.t),
      lockMode: lockMode,
      lockBehavior: lockBehavior,
      transaction: transaction,
    );
  }
}
