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

abstract class DialectVote
    implements _is.TableRow<int?>, _is.ProtocolSerialization {
  DialectVote._({
    this.id,
    required this.wordId,
    required this.voterId,
  });

  factory DialectVote({
    int? id,
    required int wordId,
    required _is.UuidValue voterId,
  }) = _DialectVoteImpl;

  factory DialectVote.fromJson(Map<String, dynamic> jsonSerialization) {
    return DialectVote(
      id: jsonSerialization['id'] as int?,
      wordId: jsonSerialization['wordId'] as int,
      voterId: _is.UuidValueJsonExtension.fromJson(
        jsonSerialization['voterId'],
      ),
    );
  }

  static final t = DialectVoteTable();

  static const db = DialectVoteRepository._();

  @override
  int? id;

  int wordId;

  _is.UuidValue voterId;

  @override
  _is.Table<int?> get table => t;

  /// Returns a shallow copy of this [DialectVote]
  /// with some or all fields replaced by the given arguments.
  @_is.useResult
  DialectVote copyWith({
    int? id,
    int? wordId,
    _is.UuidValue? voterId,
  });
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'DialectVote',
      if (id != null) 'id': id,
      'wordId': wordId,
      'voterId': voterId.toJson(),
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {};
  }

  static DialectVoteInclude include() {
    return DialectVoteInclude._();
  }

  static DialectVoteIncludeList includeList({
    _is.WhereExpressionBuilder<DialectVoteTable>? where,
    int? limit,
    int? offset,
    _is.OrderByBuilder<DialectVoteTable>? orderBy,
    _is.OrderByListBuilder<DialectVoteTable>? orderByList,
    DialectVoteInclude? include,
  }) {
    return DialectVoteIncludeList._(
      where: where,
      limit: limit,
      offset: offset,
      orderBy: orderBy?.call(DialectVote.t),
      orderByList: orderByList?.call(DialectVote.t),
      include: include,
    );
  }

  @override
  String toString() {
    return _is.SerializationManager.encode(this);
  }
}

class _Undefined {}

class _DialectVoteImpl extends DialectVote {
  _DialectVoteImpl({
    int? id,
    required int wordId,
    required _is.UuidValue voterId,
  }) : super._(
         id: id,
         wordId: wordId,
         voterId: voterId,
       );

  /// Returns a shallow copy of this [DialectVote]
  /// with some or all fields replaced by the given arguments.
  @_is.useResult
  @override
  DialectVote copyWith({
    Object? id = _Undefined,
    int? wordId,
    _is.UuidValue? voterId,
  }) {
    return DialectVote(
      id: id is int? ? id : this.id,
      wordId: wordId ?? this.wordId,
      voterId: voterId ?? this.voterId,
    );
  }
}

class DialectVoteUpdateTable extends _is.UpdateTable<DialectVoteTable> {
  DialectVoteUpdateTable(super.table);

  _is.ColumnValue<int, int> wordId(int value) => _is.ColumnValue(
    table.wordId,
    value,
  );

  _is.ColumnValue<_is.UuidValue, _is.UuidValue> voterId(_is.UuidValue value) =>
      _is.ColumnValue(
        table.voterId,
        value,
      );
}

class DialectVoteTable extends _is.Table<int?> {
  DialectVoteTable({super.tableRelation}) : super(tableName: 'dialect_vote') {
    updateTable = DialectVoteUpdateTable(this);
    wordId = _is.ColumnInt(
      'wordId',
      this,
    );
    voterId = _is.ColumnUuid(
      'voterId',
      this,
    );
  }

  late final DialectVoteUpdateTable updateTable;

  late final _is.ColumnInt wordId;

  late final _is.ColumnUuid voterId;

  @override
  List<_is.Column> get columns => [
    id,
    wordId,
    voterId,
  ];
}

class DialectVoteInclude extends _is.IncludeObject {
  DialectVoteInclude._();

  @override
  Map<String, _is.Include?> get includes => {};

  @override
  _is.Table<int?> get table => DialectVote.t;
}

class DialectVoteIncludeList extends _is.IncludeList {
  DialectVoteIncludeList._({
    _is.WhereExpressionBuilder<DialectVoteTable>? where,
    super.limit,
    super.offset,
    super.orderBy,
    super.orderByList,
    super.include,
  }) {
    super.where = where?.call(DialectVote.t);
  }

  @override
  Map<String, _is.Include?> get includes => include?.includes ?? {};

  @override
  _is.Table<int?> get table => DialectVote.t;
}

class DialectVoteRepository {
  const DialectVoteRepository._();

  /// Returns a list of [DialectVote]s matching the given query parameters.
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
  Future<List<DialectVote>> find(
    _is.DatabaseSession session, {
    _is.WhereExpressionBuilder<DialectVoteTable>? where,
    int? limit,
    int? offset,
    _is.OrderByBuilder<DialectVoteTable>? orderBy,
    _is.OrderByListBuilder<DialectVoteTable>? orderByList,
    _is.Transaction? transaction,
    _is.LockMode? lockMode,
    _is.LockBehavior? lockBehavior,
  }) async {
    return session.db.find<DialectVote>(
      where: where?.call(DialectVote.t),
      orderBy: orderBy?.call(DialectVote.t),
      orderByList: orderByList?.call(DialectVote.t),
      limit: limit,
      offset: offset,
      transaction: transaction,
      lockMode: lockMode,
      lockBehavior: lockBehavior,
    );
  }

  /// Emits [DialectVote]s matching the given query parameters every time the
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
  /// to that set. Pass [Table] instances such as `DialectVote.t`.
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
  _ida.Stream<List<DialectVote>> watch(
    _is.DatabaseSession session, {
    _is.WhereExpressionBuilder<DialectVoteTable>? where,
    int? limit,
    int? offset,
    _is.OrderByBuilder<DialectVoteTable>? orderBy,
    _is.OrderByListBuilder<DialectVoteTable>? orderByList,
    Duration? throttle = const Duration(milliseconds: 30),
    Iterable<_is.Table>? alsoTriggerOnTables,
  }) {
    return session.db.watch<DialectVote>(
      where: where?.call(DialectVote.t),
      orderBy: orderBy?.call(DialectVote.t),
      orderByList: orderByList?.call(DialectVote.t),
      limit: limit,
      offset: offset,
      throttle: throttle,
      alsoTriggerOnTables: alsoTriggerOnTables,
    );
  }

  /// Returns the first matching [DialectVote] matching the given query parameters.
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
  Future<DialectVote?> findFirstRow(
    _is.DatabaseSession session, {
    _is.WhereExpressionBuilder<DialectVoteTable>? where,
    int? offset,
    _is.OrderByBuilder<DialectVoteTable>? orderBy,
    _is.OrderByListBuilder<DialectVoteTable>? orderByList,
    _is.Transaction? transaction,
    _is.LockMode? lockMode,
    _is.LockBehavior? lockBehavior,
  }) async {
    return session.db.findFirstRow<DialectVote>(
      where: where?.call(DialectVote.t),
      orderBy: orderBy?.call(DialectVote.t),
      orderByList: orderByList?.call(DialectVote.t),
      offset: offset,
      transaction: transaction,
      lockMode: lockMode,
      lockBehavior: lockBehavior,
    );
  }

  /// Finds a single [DialectVote] by its [id] or null if no such row exists.
  Future<DialectVote?> findById(
    _is.DatabaseSession session,
    int id, {
    _is.Transaction? transaction,
    _is.LockMode? lockMode,
    _is.LockBehavior? lockBehavior,
  }) async {
    return session.db.findById<DialectVote>(
      id,
      transaction: transaction,
      lockMode: lockMode,
      lockBehavior: lockBehavior,
    );
  }

  /// Inserts all [DialectVote]s in the list and returns the inserted rows.
  ///
  /// The returned [DialectVote]s will have their `id` fields set.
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
  Future<List<DialectVote>> insert(
    _is.DatabaseSession session,
    List<DialectVote> rows, {
    _is.Transaction? transaction,
    bool ignoreConflicts = false,
    bool noReturn = false,
  }) async {
    return session.db.insert<DialectVote>(
      rows,
      transaction: transaction,
      ignoreConflicts: ignoreConflicts,
      noReturn: noReturn,
    );
  }

  /// Inserts a single [DialectVote] and returns the inserted row.
  ///
  /// The returned [DialectVote] will have its `id` field set.
  Future<DialectVote> insertRow(
    _is.DatabaseSession session,
    DialectVote row, {
    _is.Transaction? transaction,
  }) async {
    return session.db.insertRow<DialectVote>(
      row,
      transaction: transaction,
    );
  }

  /// Upserts all [DialectVote]s in the list and returns the resulting rows.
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
  /// The returned [DialectVote]s will have their `id` fields set.
  ///
  /// This is an atomic operation, meaning that if one of the rows fails,
  /// none of the rows will be affected.
  ///
  /// If [noReturn] is set to `true`, the resulting rows are not read back from
  /// the database and an empty list is returned. This avoids the overhead of
  /// transferring and deserializing the rows when the result is not needed.
  Future<List<DialectVote>> upsert(
    _is.DatabaseSession session,
    List<DialectVote> rows, {
    required _is.ColumnSelections<DialectVoteTable> conflictColumns,
    _is.ColumnSelections<DialectVoteTable>? updateColumns,
    _is.WhereExpressionBuilder<DialectVoteTable>? updateWhere,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.upsert<DialectVote>(
      rows,
      conflictColumns: conflictColumns(DialectVote.t),
      updateColumns: updateColumns?.call(DialectVote.t),
      updateWhere: updateWhere?.call(DialectVote.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Upserts a single [DialectVote] and returns the resulting row.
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
  /// The returned [DialectVote] will have its `id` field set.
  Future<DialectVote?> upsertRow(
    _is.DatabaseSession session,
    DialectVote row, {
    required _is.ColumnSelections<DialectVoteTable> conflictColumns,
    _is.ColumnSelections<DialectVoteTable>? updateColumns,
    _is.WhereExpressionBuilder<DialectVoteTable>? updateWhere,
    _is.Transaction? transaction,
  }) async {
    return session.db.upsertRow<DialectVote>(
      row,
      conflictColumns: conflictColumns(DialectVote.t),
      updateColumns: updateColumns?.call(DialectVote.t),
      updateWhere: updateWhere?.call(DialectVote.t),
      transaction: transaction,
    );
  }

  /// Updates all [DialectVote]s in the list and returns the updated rows. If
  /// [columns] is provided, only those columns will be updated. Defaults to
  /// all columns.
  /// This is an atomic operation, meaning that if one of the rows fails to
  /// update, none of the rows will be updated.
  ///
  /// If [noReturn] is set to `true`, the updated rows are not read back from
  /// the database and an empty list is returned. This avoids the overhead of
  /// transferring and deserializing the rows when the result is not needed.
  Future<List<DialectVote>> update(
    _is.DatabaseSession session,
    List<DialectVote> rows, {
    _is.ColumnSelections<DialectVoteTable>? columns,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.update<DialectVote>(
      rows,
      columns: columns?.call(DialectVote.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Updates a single [DialectVote]. The row needs to have its id set.
  /// Optionally, a list of [columns] can be provided to only update those
  /// columns. Defaults to all columns.
  Future<DialectVote> updateRow(
    _is.DatabaseSession session,
    DialectVote row, {
    _is.ColumnSelections<DialectVoteTable>? columns,
    _is.Transaction? transaction,
  }) async {
    return session.db.updateRow<DialectVote>(
      row,
      columns: columns?.call(DialectVote.t),
      transaction: transaction,
    );
  }

  /// Updates a single [DialectVote] by its [id] with the specified [columnValues].
  /// Returns the updated row or null if no row with the given id exists.
  Future<DialectVote?> updateById(
    _is.DatabaseSession session,
    int id, {
    required _is.ColumnValueListBuilder<DialectVoteUpdateTable> columnValues,
    _is.Transaction? transaction,
  }) async {
    return session.db.updateById<DialectVote>(
      id,
      columnValues: columnValues(DialectVote.t.updateTable),
      transaction: transaction,
    );
  }

  /// Updates all [DialectVote]s matching the [where] expression with the specified [columnValues].
  /// Returns the list of updated rows.
  ///
  /// If [noReturn] is set to `true`, the updated rows are not read back from
  /// the database and an empty list is returned. This avoids the overhead of
  /// transferring and deserializing the rows when the result is not needed.
  Future<List<DialectVote>> updateWhere(
    _is.DatabaseSession session, {
    required _is.ColumnValueListBuilder<DialectVoteUpdateTable> columnValues,
    required _is.WhereExpressionBuilder<DialectVoteTable> where,
    int? limit,
    int? offset,
    _is.OrderByBuilder<DialectVoteTable>? orderBy,
    _is.OrderByListBuilder<DialectVoteTable>? orderByList,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.updateWhere<DialectVote>(
      columnValues: columnValues(DialectVote.t.updateTable),
      where: where(DialectVote.t),
      limit: limit,
      offset: offset,
      orderBy: orderBy?.call(DialectVote.t),
      orderByList: orderByList?.call(DialectVote.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Deletes all [DialectVote]s in the list and returns the deleted rows.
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
  Future<List<DialectVote>> delete(
    _is.DatabaseSession session,
    List<DialectVote> rows, {
    _is.OrderByBuilder<DialectVoteTable>? orderBy,
    _is.OrderByListBuilder<DialectVoteTable>? orderByList,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.delete<DialectVote>(
      rows,
      orderBy: orderBy?.call(DialectVote.t),
      orderByList: orderByList?.call(DialectVote.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Deletes a single [DialectVote].
  Future<DialectVote> deleteRow(
    _is.DatabaseSession session,
    DialectVote row, {
    _is.Transaction? transaction,
  }) async {
    return session.db.deleteRow<DialectVote>(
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
  Future<List<DialectVote>> deleteWhere(
    _is.DatabaseSession session, {
    required _is.WhereExpressionBuilder<DialectVoteTable> where,
    _is.OrderByBuilder<DialectVoteTable>? orderBy,
    _is.OrderByListBuilder<DialectVoteTable>? orderByList,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.deleteWhere<DialectVote>(
      where: where(DialectVote.t),
      orderBy: orderBy?.call(DialectVote.t),
      orderByList: orderByList?.call(DialectVote.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Counts the number of rows matching the [where] expression. If omitted,
  /// will return the count of all rows in the table.
  Future<int> count(
    _is.DatabaseSession session, {
    _is.WhereExpressionBuilder<DialectVoteTable>? where,
    int? limit,
    _is.Transaction? transaction,
  }) async {
    return session.db.count<DialectVote>(
      where: where?.call(DialectVote.t),
      limit: limit,
      transaction: transaction,
    );
  }

  /// Acquires row-level locks on [DialectVote] rows matching the [where] expression.
  Future<void> lockRows(
    _is.DatabaseSession session, {
    required _is.WhereExpressionBuilder<DialectVoteTable> where,
    required _is.LockMode lockMode,
    required _is.Transaction transaction,
    _is.LockBehavior lockBehavior = _is.LockBehavior.wait,
  }) async {
    return session.db.lockRows<DialectVote>(
      where: where(DialectVote.t),
      lockMode: lockMode,
      lockBehavior: lockBehavior,
      transaction: transaction,
    );
  }
}
