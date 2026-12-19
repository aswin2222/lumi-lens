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

/// One round of exercise in a room.
abstract class Workout
    implements _is.TableRow<int?>, _is.ProtocolSerialization {
  Workout._({
    this.id,
    required this.ownerId,
    required this.clientId,
    required this.room,
    required this.exercise,
    required this.reps,
    required this.score,
    required this.startedAt,
  });

  factory Workout({
    int? id,
    required _is.UuidValue ownerId,
    required _is.UuidValue clientId,
    required String room,
    required String exercise,
    required int reps,
    required int score,
    required DateTime startedAt,
  }) = _WorkoutImpl;

  factory Workout.fromJson(Map<String, dynamic> jsonSerialization) {
    return Workout(
      id: jsonSerialization['id'] as int?,
      ownerId: _is.UuidValueJsonExtension.fromJson(
        jsonSerialization['ownerId'],
      ),
      clientId: _is.UuidValueJsonExtension.fromJson(
        jsonSerialization['clientId'],
      ),
      room: jsonSerialization['room'] as String,
      exercise: jsonSerialization['exercise'] as String,
      reps: jsonSerialization['reps'] as int,
      score: jsonSerialization['score'] as int,
      startedAt: _is.DateTimeJsonExtension.fromJson(
        jsonSerialization['startedAt'],
      ),
    );
  }

  static final t = WorkoutTable();

  static const db = WorkoutRepository._();

  @override
  int? id;

  _is.UuidValue ownerId;

  /// Made on the phone, so each rep updates the same round.
  _is.UuidValue clientId;

  String room;

  String exercise;

  int reps;

  int score;

  DateTime startedAt;

  @override
  _is.Table<int?> get table => t;

  /// Returns a shallow copy of this [Workout]
  /// with some or all fields replaced by the given arguments.
  @_is.useResult
  Workout copyWith({
    int? id,
    _is.UuidValue? ownerId,
    _is.UuidValue? clientId,
    String? room,
    String? exercise,
    int? reps,
    int? score,
    DateTime? startedAt,
  });
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'Workout',
      if (id != null) 'id': id,
      'ownerId': ownerId.toJson(),
      'clientId': clientId.toJson(),
      'room': room,
      'exercise': exercise,
      'reps': reps,
      'score': score,
      'startedAt': startedAt.toJson(),
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {};
  }

  static WorkoutInclude include() {
    return WorkoutInclude._();
  }

  static WorkoutIncludeList includeList({
    _is.WhereExpressionBuilder<WorkoutTable>? where,
    int? limit,
    int? offset,
    _is.OrderByBuilder<WorkoutTable>? orderBy,
    _is.OrderByListBuilder<WorkoutTable>? orderByList,
    WorkoutInclude? include,
  }) {
    return WorkoutIncludeList._(
      where: where,
      limit: limit,
      offset: offset,
      orderBy: orderBy?.call(Workout.t),
      orderByList: orderByList?.call(Workout.t),
      include: include,
    );
  }

  @override
  String toString() {
    return _is.SerializationManager.encode(this);
  }
}

class _Undefined {}

class _WorkoutImpl extends Workout {
  _WorkoutImpl({
    int? id,
    required _is.UuidValue ownerId,
    required _is.UuidValue clientId,
    required String room,
    required String exercise,
    required int reps,
    required int score,
    required DateTime startedAt,
  }) : super._(
         id: id,
         ownerId: ownerId,
         clientId: clientId,
         room: room,
         exercise: exercise,
         reps: reps,
         score: score,
         startedAt: startedAt,
       );

  /// Returns a shallow copy of this [Workout]
  /// with some or all fields replaced by the given arguments.
  @_is.useResult
  @override
  Workout copyWith({
    Object? id = _Undefined,
    _is.UuidValue? ownerId,
    _is.UuidValue? clientId,
    String? room,
    String? exercise,
    int? reps,
    int? score,
    DateTime? startedAt,
  }) {
    return Workout(
      id: id is int? ? id : this.id,
      ownerId: ownerId ?? this.ownerId,
      clientId: clientId ?? this.clientId,
      room: room ?? this.room,
      exercise: exercise ?? this.exercise,
      reps: reps ?? this.reps,
      score: score ?? this.score,
      startedAt: startedAt ?? this.startedAt,
    );
  }
}

class WorkoutUpdateTable extends _is.UpdateTable<WorkoutTable> {
  WorkoutUpdateTable(super.table);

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

  _is.ColumnValue<String, String> exercise(String value) => _is.ColumnValue(
    table.exercise,
    value,
  );

  _is.ColumnValue<int, int> reps(int value) => _is.ColumnValue(
    table.reps,
    value,
  );

  _is.ColumnValue<int, int> score(int value) => _is.ColumnValue(
    table.score,
    value,
  );

  _is.ColumnValue<DateTime, DateTime> startedAt(DateTime value) =>
      _is.ColumnValue(
        table.startedAt,
        value,
      );
}

class WorkoutTable extends _is.Table<int?> {
  WorkoutTable({super.tableRelation}) : super(tableName: 'workout') {
    updateTable = WorkoutUpdateTable(this);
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
    exercise = _is.ColumnString(
      'exercise',
      this,
    );
    reps = _is.ColumnInt(
      'reps',
      this,
    );
    score = _is.ColumnInt(
      'score',
      this,
    );
    startedAt = _is.ColumnDateTime(
      'startedAt',
      this,
    );
  }

  late final WorkoutUpdateTable updateTable;

  late final _is.ColumnUuid ownerId;

  /// Made on the phone, so each rep updates the same round.
  late final _is.ColumnUuid clientId;

  late final _is.ColumnString room;

  late final _is.ColumnString exercise;

  late final _is.ColumnInt reps;

  late final _is.ColumnInt score;

  late final _is.ColumnDateTime startedAt;

  @override
  List<_is.Column> get columns => [
    id,
    ownerId,
    clientId,
    room,
    exercise,
    reps,
    score,
    startedAt,
  ];
}

class WorkoutInclude extends _is.IncludeObject {
  WorkoutInclude._();

  @override
  Map<String, _is.Include?> get includes => {};

  @override
  _is.Table<int?> get table => Workout.t;
}

class WorkoutIncludeList extends _is.IncludeList {
  WorkoutIncludeList._({
    _is.WhereExpressionBuilder<WorkoutTable>? where,
    super.limit,
    super.offset,
    super.orderBy,
    super.orderByList,
    super.include,
  }) {
    super.where = where?.call(Workout.t);
  }

  @override
  Map<String, _is.Include?> get includes => include?.includes ?? {};

  @override
  _is.Table<int?> get table => Workout.t;
}

class WorkoutRepository {
  const WorkoutRepository._();

  /// Returns a list of [Workout]s matching the given query parameters.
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
  Future<List<Workout>> find(
    _is.DatabaseSession session, {
    _is.WhereExpressionBuilder<WorkoutTable>? where,
    int? limit,
    int? offset,
    _is.OrderByBuilder<WorkoutTable>? orderBy,
    _is.OrderByListBuilder<WorkoutTable>? orderByList,
    _is.Transaction? transaction,
    _is.LockMode? lockMode,
    _is.LockBehavior? lockBehavior,
  }) async {
    return session.db.find<Workout>(
      where: where?.call(Workout.t),
      orderBy: orderBy?.call(Workout.t),
      orderByList: orderByList?.call(Workout.t),
      limit: limit,
      offset: offset,
      transaction: transaction,
      lockMode: lockMode,
      lockBehavior: lockBehavior,
    );
  }

  /// Emits [Workout]s matching the given query parameters every time the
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
  /// to that set. Pass [Table] instances such as `Workout.t`.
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
  _ida.Stream<List<Workout>> watch(
    _is.DatabaseSession session, {
    _is.WhereExpressionBuilder<WorkoutTable>? where,
    int? limit,
    int? offset,
    _is.OrderByBuilder<WorkoutTable>? orderBy,
    _is.OrderByListBuilder<WorkoutTable>? orderByList,
    Duration? throttle = const Duration(milliseconds: 30),
    Iterable<_is.Table>? alsoTriggerOnTables,
  }) {
    return session.db.watch<Workout>(
      where: where?.call(Workout.t),
      orderBy: orderBy?.call(Workout.t),
      orderByList: orderByList?.call(Workout.t),
      limit: limit,
      offset: offset,
      throttle: throttle,
      alsoTriggerOnTables: alsoTriggerOnTables,
    );
  }

  /// Returns the first matching [Workout] matching the given query parameters.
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
  Future<Workout?> findFirstRow(
    _is.DatabaseSession session, {
    _is.WhereExpressionBuilder<WorkoutTable>? where,
    int? offset,
    _is.OrderByBuilder<WorkoutTable>? orderBy,
    _is.OrderByListBuilder<WorkoutTable>? orderByList,
    _is.Transaction? transaction,
    _is.LockMode? lockMode,
    _is.LockBehavior? lockBehavior,
  }) async {
    return session.db.findFirstRow<Workout>(
      where: where?.call(Workout.t),
      orderBy: orderBy?.call(Workout.t),
      orderByList: orderByList?.call(Workout.t),
      offset: offset,
      transaction: transaction,
      lockMode: lockMode,
      lockBehavior: lockBehavior,
    );
  }

  /// Finds a single [Workout] by its [id] or null if no such row exists.
  Future<Workout?> findById(
    _is.DatabaseSession session,
    int id, {
    _is.Transaction? transaction,
    _is.LockMode? lockMode,
    _is.LockBehavior? lockBehavior,
  }) async {
    return session.db.findById<Workout>(
      id,
      transaction: transaction,
      lockMode: lockMode,
      lockBehavior: lockBehavior,
    );
  }

  /// Inserts all [Workout]s in the list and returns the inserted rows.
  ///
  /// The returned [Workout]s will have their `id` fields set.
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
  Future<List<Workout>> insert(
    _is.DatabaseSession session,
    List<Workout> rows, {
    _is.Transaction? transaction,
    bool ignoreConflicts = false,
    bool noReturn = false,
  }) async {
    return session.db.insert<Workout>(
      rows,
      transaction: transaction,
      ignoreConflicts: ignoreConflicts,
      noReturn: noReturn,
    );
  }

  /// Inserts a single [Workout] and returns the inserted row.
  ///
  /// The returned [Workout] will have its `id` field set.
  Future<Workout> insertRow(
    _is.DatabaseSession session,
    Workout row, {
    _is.Transaction? transaction,
  }) async {
    return session.db.insertRow<Workout>(
      row,
      transaction: transaction,
    );
  }

  /// Upserts all [Workout]s in the list and returns the resulting rows.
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
  /// The returned [Workout]s will have their `id` fields set.
  ///
  /// This is an atomic operation, meaning that if one of the rows fails,
  /// none of the rows will be affected.
  ///
  /// If [noReturn] is set to `true`, the resulting rows are not read back from
  /// the database and an empty list is returned. This avoids the overhead of
  /// transferring and deserializing the rows when the result is not needed.
  Future<List<Workout>> upsert(
    _is.DatabaseSession session,
    List<Workout> rows, {
    required _is.ColumnSelections<WorkoutTable> conflictColumns,
    _is.ColumnSelections<WorkoutTable>? updateColumns,
    _is.WhereExpressionBuilder<WorkoutTable>? updateWhere,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.upsert<Workout>(
      rows,
      conflictColumns: conflictColumns(Workout.t),
      updateColumns: updateColumns?.call(Workout.t),
      updateWhere: updateWhere?.call(Workout.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Upserts a single [Workout] and returns the resulting row.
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
  /// The returned [Workout] will have its `id` field set.
  Future<Workout?> upsertRow(
    _is.DatabaseSession session,
    Workout row, {
    required _is.ColumnSelections<WorkoutTable> conflictColumns,
    _is.ColumnSelections<WorkoutTable>? updateColumns,
    _is.WhereExpressionBuilder<WorkoutTable>? updateWhere,
    _is.Transaction? transaction,
  }) async {
    return session.db.upsertRow<Workout>(
      row,
      conflictColumns: conflictColumns(Workout.t),
      updateColumns: updateColumns?.call(Workout.t),
      updateWhere: updateWhere?.call(Workout.t),
      transaction: transaction,
    );
  }

  /// Updates all [Workout]s in the list and returns the updated rows. If
  /// [columns] is provided, only those columns will be updated. Defaults to
  /// all columns.
  /// This is an atomic operation, meaning that if one of the rows fails to
  /// update, none of the rows will be updated.
  ///
  /// If [noReturn] is set to `true`, the updated rows are not read back from
  /// the database and an empty list is returned. This avoids the overhead of
  /// transferring and deserializing the rows when the result is not needed.
  Future<List<Workout>> update(
    _is.DatabaseSession session,
    List<Workout> rows, {
    _is.ColumnSelections<WorkoutTable>? columns,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.update<Workout>(
      rows,
      columns: columns?.call(Workout.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Updates a single [Workout]. The row needs to have its id set.
  /// Optionally, a list of [columns] can be provided to only update those
  /// columns. Defaults to all columns.
  Future<Workout> updateRow(
    _is.DatabaseSession session,
    Workout row, {
    _is.ColumnSelections<WorkoutTable>? columns,
    _is.Transaction? transaction,
  }) async {
    return session.db.updateRow<Workout>(
      row,
      columns: columns?.call(Workout.t),
      transaction: transaction,
    );
  }

  /// Updates a single [Workout] by its [id] with the specified [columnValues].
  /// Returns the updated row or null if no row with the given id exists.
  Future<Workout?> updateById(
    _is.DatabaseSession session,
    int id, {
    required _is.ColumnValueListBuilder<WorkoutUpdateTable> columnValues,
    _is.Transaction? transaction,
  }) async {
    return session.db.updateById<Workout>(
      id,
      columnValues: columnValues(Workout.t.updateTable),
      transaction: transaction,
    );
  }

  /// Updates all [Workout]s matching the [where] expression with the specified [columnValues].
  /// Returns the list of updated rows.
  ///
  /// If [noReturn] is set to `true`, the updated rows are not read back from
  /// the database and an empty list is returned. This avoids the overhead of
  /// transferring and deserializing the rows when the result is not needed.
  Future<List<Workout>> updateWhere(
    _is.DatabaseSession session, {
    required _is.ColumnValueListBuilder<WorkoutUpdateTable> columnValues,
    required _is.WhereExpressionBuilder<WorkoutTable> where,
    int? limit,
    int? offset,
    _is.OrderByBuilder<WorkoutTable>? orderBy,
    _is.OrderByListBuilder<WorkoutTable>? orderByList,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.updateWhere<Workout>(
      columnValues: columnValues(Workout.t.updateTable),
      where: where(Workout.t),
      limit: limit,
      offset: offset,
      orderBy: orderBy?.call(Workout.t),
      orderByList: orderByList?.call(Workout.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Deletes all [Workout]s in the list and returns the deleted rows.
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
  Future<List<Workout>> delete(
    _is.DatabaseSession session,
    List<Workout> rows, {
    _is.OrderByBuilder<WorkoutTable>? orderBy,
    _is.OrderByListBuilder<WorkoutTable>? orderByList,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.delete<Workout>(
      rows,
      orderBy: orderBy?.call(Workout.t),
      orderByList: orderByList?.call(Workout.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Deletes a single [Workout].
  Future<Workout> deleteRow(
    _is.DatabaseSession session,
    Workout row, {
    _is.Transaction? transaction,
  }) async {
    return session.db.deleteRow<Workout>(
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
  Future<List<Workout>> deleteWhere(
    _is.DatabaseSession session, {
    required _is.WhereExpressionBuilder<WorkoutTable> where,
    _is.OrderByBuilder<WorkoutTable>? orderBy,
    _is.OrderByListBuilder<WorkoutTable>? orderByList,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.deleteWhere<Workout>(
      where: where(Workout.t),
      orderBy: orderBy?.call(Workout.t),
      orderByList: orderByList?.call(Workout.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Counts the number of rows matching the [where] expression. If omitted,
  /// will return the count of all rows in the table.
  Future<int> count(
    _is.DatabaseSession session, {
    _is.WhereExpressionBuilder<WorkoutTable>? where,
    int? limit,
    _is.Transaction? transaction,
  }) async {
    return session.db.count<Workout>(
      where: where?.call(Workout.t),
      limit: limit,
      transaction: transaction,
    );
  }

  /// Acquires row-level locks on [Workout] rows matching the [where] expression.
  Future<void> lockRows(
    _is.DatabaseSession session, {
    required _is.WhereExpressionBuilder<WorkoutTable> where,
    required _is.LockMode lockMode,
    required _is.Transaction transaction,
    _is.LockBehavior lockBehavior = _is.LockBehavior.wait,
  }) async {
    return session.db.lockRows<Workout>(
      where: where(Workout.t),
      lockMode: lockMode,
      lockBehavior: lockBehavior,
      transaction: transaction,
    );
  }
}
