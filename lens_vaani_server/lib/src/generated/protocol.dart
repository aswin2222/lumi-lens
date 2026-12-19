/* AUTOMATICALLY GENERATED CODE DO NOT MODIFY */
/*   To generate run: "serverpod generate"    */

// ignore_for_file: implementation_imports
// ignore_for_file: library_private_types_in_public_api
// ignore_for_file: non_constant_identifier_names
// ignore_for_file: public_member_api_docs
// ignore_for_file: type_literal_in_constant_pattern
// ignore_for_file: use_super_parameters
// ignore_for_file: invalid_use_of_internal_member
// ignore_for_file: dead_code, unnecessary_type_check

// ignore_for_file: no_leading_underscores_for_library_prefixes
import 'package:lens_vaani_server/src/generated/dialect_view.dart' as _iwy8ezvh;
import 'package:serverpod/protocol.dart' as _isp;
import 'package:serverpod/serverpod.dart' as _is;
import 'package:serverpod_auth_core_server/serverpod_auth_core_server.dart'
    as _iacs;
import 'package:serverpod_auth_idp_server/serverpod_auth_idp_server.dart'
    as _iais;
import 'bad_input.dart' as _ie3jpg2i;
import 'dialect_view.dart' as _iz3d9y8x;
import 'dialect_vote.dart' as _iaez1ya7;
import 'dialect_word.dart' as _iy52nuvc;
import 'find.dart' as _icgkxdce;
import 'player.dart' as _imuqra0a;
import 'room_changed.dart' as _i62fl5qk;
import 'room_view.dart' as _ivhokgt7;
import 'score_row.dart' as _iz5k10de;
import 'wall_item.dart' as _ik4xh9w3;
import 'workout.dart' as _ii7lpg8y;
export 'bad_input.dart';
export 'dialect_view.dart';
export 'dialect_vote.dart';
export 'dialect_word.dart';
export 'find.dart';
export 'player.dart';
export 'room_changed.dart';
export 'room_view.dart';
export 'score_row.dart';
export 'wall_item.dart';
export 'workout.dart';

class Protocol extends _is.DatabaseSerializationManager
    implements _is.DatabaseProtocolDeserializationProvider {
  Protocol._();

  factory Protocol() => _instance;

  static final Protocol _instance = Protocol._().._registerHostProtocols();

  @override
  _is.ProtocolDeserialization get deserializationMetadata =>
      _is.ProtocolDeserialization.cached(
        this,
        types: const [
          _is.getType<_ie3jpg2i.BadInput>,
          _is.getType<_iz3d9y8x.DialectView>,
          _is.getType<_iaez1ya7.DialectVote>,
          _is.getType<_iy52nuvc.DialectWord>,
          _is.getType<_icgkxdce.Find>,
          _is.getType<_imuqra0a.Player>,
          _is.getType<_i62fl5qk.RoomChanged>,
          _is.getType<_ivhokgt7.RoomView>,
          _is.getType<_iz5k10de.ScoreRow>,
          _is.getType<_ik4xh9w3.WallItem>,
          _is.getType<_ii7lpg8y.Workout>,
          _is.getType<_ie3jpg2i.BadInput?>,
          _is.getType<_iz3d9y8x.DialectView?>,
          _is.getType<_iaez1ya7.DialectVote?>,
          _is.getType<_iy52nuvc.DialectWord?>,
          _is.getType<_icgkxdce.Find?>,
          _is.getType<_imuqra0a.Player?>,
          _is.getType<_i62fl5qk.RoomChanged?>,
          _is.getType<_ivhokgt7.RoomView?>,
          _is.getType<_iz5k10de.ScoreRow?>,
          _is.getType<_ik4xh9w3.WallItem?>,
          _is.getType<_ii7lpg8y.Workout?>,
          _is.getType<List<_iz5k10de.ScoreRow>>,
          _is.getType<List<_ik4xh9w3.WallItem>>,
          _is.getType<List<_iwy8ezvh.DialectView>>,
        ],
        modules: const [
          _iais.Protocol.new,
          _iacs.Protocol.new,
          _isp.Protocol.new,
        ],
        classNames: const [
          'BadInput',
          'DialectView',
          'DialectVote',
          'DialectWord',
          'Find',
          'Player',
          'RoomChanged',
          'RoomView',
          'ScoreRow',
          'WallItem',
          'Workout',
        ],
      );

  static List<_isp.TableDefinition> get targetTableDefinitions => [
    ..._ownTableDefinitions,
    ..._iais.Protocol().getOwnTableDefinitions(),
    ..._iacs.Protocol().getOwnTableDefinitions(),
    ..._isp.Protocol.targetTableDefinitions,
  ];

  static List<_isp.TableDefinition> get _ownTableDefinitions => [
    _isp.TableDefinition(
      name: 'dialect_vote',
      dartName: 'DialectVote',
      schema: 'public',
      module: 'lens_vaani',
      columns: [
        _isp.ColumnDefinition(
          name: 'id',
          columnType: _isp.ColumnType.bigint,
          isNullable: false,
          dartType: 'int?',
          columnDefault: 'serial',
        ),
        _isp.ColumnDefinition(
          name: 'wordId',
          columnType: _isp.ColumnType.bigint,
          isNullable: false,
          dartType: 'int',
        ),
        _isp.ColumnDefinition(
          name: 'voterId',
          columnType: _isp.ColumnType.uuid,
          isNullable: false,
          dartType: 'UuidValue',
        ),
      ],
      foreignKeys: [],
      indexes: [
        _isp.IndexDefinition(
          indexName: 'dialect_vote_idx',
          tableSpace: null,
          elements: [
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'wordId',
            ),
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'voterId',
            ),
          ],
          type: 'btree',
          isUnique: true,
          isPrimary: false,
        ),
      ],
      managed: true,
    ),
    _isp.TableDefinition(
      name: 'dialect_word',
      dartName: 'DialectWord',
      schema: 'public',
      module: 'lens_vaani',
      columns: [
        _isp.ColumnDefinition(
          name: 'id',
          columnType: _isp.ColumnType.bigint,
          isNullable: false,
          dartType: 'int?',
          columnDefault: 'serial',
        ),
        _isp.ColumnDefinition(
          name: 'ownerId',
          columnType: _isp.ColumnType.uuid,
          isNullable: false,
          dartType: 'UuidValue',
        ),
        _isp.ColumnDefinition(
          name: 'label',
          columnType: _isp.ColumnType.text,
          isNullable: false,
          dartType: 'String',
        ),
        _isp.ColumnDefinition(
          name: 'lang',
          columnType: _isp.ColumnType.text,
          isNullable: false,
          dartType: 'String',
        ),
        _isp.ColumnDefinition(
          name: 'word',
          columnType: _isp.ColumnType.text,
          isNullable: false,
          dartType: 'String',
        ),
        _isp.ColumnDefinition(
          name: 'district',
          columnType: _isp.ColumnType.text,
          isNullable: false,
          dartType: 'String',
        ),
      ],
      foreignKeys: [],
      indexes: [
        _isp.IndexDefinition(
          indexName: 'dialect_word_idx',
          tableSpace: null,
          elements: [
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'label',
            ),
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'lang',
            ),
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'word',
            ),
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'district',
            ),
          ],
          type: 'btree',
          isUnique: true,
          isPrimary: false,
        ),
      ],
      managed: true,
    ),
    _isp.TableDefinition(
      name: 'find',
      dartName: 'Find',
      schema: 'public',
      module: 'lens_vaani',
      columns: [
        _isp.ColumnDefinition(
          name: 'id',
          columnType: _isp.ColumnType.bigint,
          isNullable: false,
          dartType: 'int?',
          columnDefault: 'serial',
        ),
        _isp.ColumnDefinition(
          name: 'ownerId',
          columnType: _isp.ColumnType.uuid,
          isNullable: false,
          dartType: 'UuidValue',
        ),
        _isp.ColumnDefinition(
          name: 'clientId',
          columnType: _isp.ColumnType.uuid,
          isNullable: false,
          dartType: 'UuidValue',
        ),
        _isp.ColumnDefinition(
          name: 'room',
          columnType: _isp.ColumnType.text,
          isNullable: false,
          dartType: 'String',
        ),
        _isp.ColumnDefinition(
          name: 'label',
          columnType: _isp.ColumnType.text,
          isNullable: false,
          dartType: 'String',
        ),
        _isp.ColumnDefinition(
          name: 'word',
          columnType: _isp.ColumnType.text,
          isNullable: false,
          dartType: 'String',
        ),
        _isp.ColumnDefinition(
          name: 'lang',
          columnType: _isp.ColumnType.text,
          isNullable: false,
          dartType: 'String',
        ),
        _isp.ColumnDefinition(
          name: 'photoPath',
          columnType: _isp.ColumnType.text,
          isNullable: false,
          dartType: 'String',
        ),
        _isp.ColumnDefinition(
          name: 'createdAt',
          columnType: _isp.ColumnType.timestampWithoutTimeZone,
          isNullable: false,
          dartType: 'DateTime',
        ),
      ],
      foreignKeys: [],
      indexes: [
        _isp.IndexDefinition(
          indexName: 'find_client_idx',
          tableSpace: null,
          elements: [
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'ownerId',
            ),
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'clientId',
            ),
          ],
          type: 'btree',
          isUnique: true,
          isPrimary: false,
        ),
        _isp.IndexDefinition(
          indexName: 'find_room_idx',
          tableSpace: null,
          elements: [
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'room',
            ),
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'createdAt',
            ),
          ],
          type: 'btree',
          isUnique: false,
          isPrimary: false,
        ),
      ],
      managed: true,
    ),
    _isp.TableDefinition(
      name: 'player',
      dartName: 'Player',
      schema: 'public',
      module: 'lens_vaani',
      columns: [
        _isp.ColumnDefinition(
          name: 'id',
          columnType: _isp.ColumnType.bigint,
          isNullable: false,
          dartType: 'int?',
          columnDefault: 'serial',
        ),
        _isp.ColumnDefinition(
          name: 'authUserId',
          columnType: _isp.ColumnType.uuid,
          isNullable: false,
          dartType: 'UuidValue',
        ),
        _isp.ColumnDefinition(
          name: 'nickname',
          columnType: _isp.ColumnType.text,
          isNullable: false,
          dartType: 'String',
        ),
      ],
      foreignKeys: [],
      indexes: [
        _isp.IndexDefinition(
          indexName: 'player_user_idx',
          tableSpace: null,
          elements: [
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'authUserId',
            ),
          ],
          type: 'btree',
          isUnique: true,
          isPrimary: false,
        ),
      ],
      managed: true,
    ),
    _isp.TableDefinition(
      name: 'workout',
      dartName: 'Workout',
      schema: 'public',
      module: 'lens_vaani',
      columns: [
        _isp.ColumnDefinition(
          name: 'id',
          columnType: _isp.ColumnType.bigint,
          isNullable: false,
          dartType: 'int?',
          columnDefault: 'serial',
        ),
        _isp.ColumnDefinition(
          name: 'ownerId',
          columnType: _isp.ColumnType.uuid,
          isNullable: false,
          dartType: 'UuidValue',
        ),
        _isp.ColumnDefinition(
          name: 'clientId',
          columnType: _isp.ColumnType.uuid,
          isNullable: false,
          dartType: 'UuidValue',
        ),
        _isp.ColumnDefinition(
          name: 'room',
          columnType: _isp.ColumnType.text,
          isNullable: false,
          dartType: 'String',
        ),
        _isp.ColumnDefinition(
          name: 'exercise',
          columnType: _isp.ColumnType.text,
          isNullable: false,
          dartType: 'String',
        ),
        _isp.ColumnDefinition(
          name: 'reps',
          columnType: _isp.ColumnType.bigint,
          isNullable: false,
          dartType: 'int',
        ),
        _isp.ColumnDefinition(
          name: 'score',
          columnType: _isp.ColumnType.bigint,
          isNullable: false,
          dartType: 'int',
        ),
        _isp.ColumnDefinition(
          name: 'startedAt',
          columnType: _isp.ColumnType.timestampWithoutTimeZone,
          isNullable: false,
          dartType: 'DateTime',
        ),
      ],
      foreignKeys: [],
      indexes: [
        _isp.IndexDefinition(
          indexName: 'workout_client_idx',
          tableSpace: null,
          elements: [
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'ownerId',
            ),
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'clientId',
            ),
          ],
          type: 'btree',
          isUnique: true,
          isPrimary: false,
        ),
        _isp.IndexDefinition(
          indexName: 'workout_room_idx',
          tableSpace: null,
          elements: [
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'room',
            ),
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'startedAt',
            ),
          ],
          type: 'btree',
          isUnique: false,
          isPrimary: false,
        ),
      ],
      managed: true,
    ),
  ];

  static String? getClassNameFromObjectJson(dynamic data) =>
      _is.ProtocolDeserialization.readClassName(data);

  @override
  T deserialize<T>(
    dynamic data, [
    Type? t,
  ]) {
    t ??= T;
    final rawDataClassName = _is.ProtocolDeserialization.readClassName(data);
    final dataClassName = rawDataClassName;
    if (dataClassName != null && dataClassName != getClassNameForType(t)) {
      try {
        return deserializeByClassName({
          'className': dataClassName,
          'data': data,
        });
      } on _is.DeserializationClassNameNotFoundException catch (_) {
        // If the className is not recognized (e.g., older client receiving
        // data with a new subtype), fall back to deserializing without the
        // className, using the expected type T.
      }
    }

    if (t == _ie3jpg2i.BadInput) {
      return _ie3jpg2i.BadInput.fromJson(data) as T;
    }
    if (t == _iz3d9y8x.DialectView) {
      return _iz3d9y8x.DialectView.fromJson(data) as T;
    }
    if (t == _iaez1ya7.DialectVote) {
      return _iaez1ya7.DialectVote.fromJson(data) as T;
    }
    if (t == _iy52nuvc.DialectWord) {
      return _iy52nuvc.DialectWord.fromJson(data) as T;
    }
    if (t == _icgkxdce.Find) {
      return _icgkxdce.Find.fromJson(data) as T;
    }
    if (t == _imuqra0a.Player) {
      return _imuqra0a.Player.fromJson(data) as T;
    }
    if (t == _i62fl5qk.RoomChanged) {
      return _i62fl5qk.RoomChanged.fromJson(data) as T;
    }
    if (t == _ivhokgt7.RoomView) {
      return _ivhokgt7.RoomView.fromJson(data) as T;
    }
    if (t == _iz5k10de.ScoreRow) {
      return _iz5k10de.ScoreRow.fromJson(data) as T;
    }
    if (t == _ik4xh9w3.WallItem) {
      return _ik4xh9w3.WallItem.fromJson(data) as T;
    }
    if (t == _ii7lpg8y.Workout) {
      return _ii7lpg8y.Workout.fromJson(data) as T;
    }
    if (t == _is.getType<_ie3jpg2i.BadInput?>()) {
      return (data != null ? _ie3jpg2i.BadInput.fromJson(data) : null) as T;
    }
    if (t == _is.getType<_iz3d9y8x.DialectView?>()) {
      return (data != null ? _iz3d9y8x.DialectView.fromJson(data) : null) as T;
    }
    if (t == _is.getType<_iaez1ya7.DialectVote?>()) {
      return (data != null ? _iaez1ya7.DialectVote.fromJson(data) : null) as T;
    }
    if (t == _is.getType<_iy52nuvc.DialectWord?>()) {
      return (data != null ? _iy52nuvc.DialectWord.fromJson(data) : null) as T;
    }
    if (t == _is.getType<_icgkxdce.Find?>()) {
      return (data != null ? _icgkxdce.Find.fromJson(data) : null) as T;
    }
    if (t == _is.getType<_imuqra0a.Player?>()) {
      return (data != null ? _imuqra0a.Player.fromJson(data) : null) as T;
    }
    if (t == _is.getType<_i62fl5qk.RoomChanged?>()) {
      return (data != null ? _i62fl5qk.RoomChanged.fromJson(data) : null) as T;
    }
    if (t == _is.getType<_ivhokgt7.RoomView?>()) {
      return (data != null ? _ivhokgt7.RoomView.fromJson(data) : null) as T;
    }
    if (t == _is.getType<_iz5k10de.ScoreRow?>()) {
      return (data != null ? _iz5k10de.ScoreRow.fromJson(data) : null) as T;
    }
    if (t == _is.getType<_ik4xh9w3.WallItem?>()) {
      return (data != null ? _ik4xh9w3.WallItem.fromJson(data) : null) as T;
    }
    if (t == _is.getType<_ii7lpg8y.Workout?>()) {
      return (data != null ? _ii7lpg8y.Workout.fromJson(data) : null) as T;
    }
    if (t == List<_iz5k10de.ScoreRow>) {
      return (data as List)
              .map((e) => deserialize<_iz5k10de.ScoreRow>(e))
              .toList()
          as T;
    }
    if (t == List<_ik4xh9w3.WallItem>) {
      return (data as List)
              .map((e) => deserialize<_ik4xh9w3.WallItem>(e))
              .toList()
          as T;
    }
    if (t == List<_iwy8ezvh.DialectView>) {
      return (data as List)
              .map((e) => deserialize<_iwy8ezvh.DialectView>(e))
              .toList()
          as T;
    }
    final modules = deserializationMetadata.modulesForDeserialization(
      t,
      className: rawDataClassName,
    );
    for (final module in modules) {
      try {
        return module.deserialize<T>(data, t);
      } on _is.DeserializationTypeNotFoundException catch (_) {}
    }

    return super.deserialize<T>(data, t);
  }

  static String? getClassNameForType(Type type) {
    return switch (type) {
      _ie3jpg2i.BadInput => 'BadInput',
      _iz3d9y8x.DialectView => 'DialectView',
      _iaez1ya7.DialectVote => 'DialectVote',
      _iy52nuvc.DialectWord => 'DialectWord',
      _icgkxdce.Find => 'Find',
      _imuqra0a.Player => 'Player',
      _i62fl5qk.RoomChanged => 'RoomChanged',
      _ivhokgt7.RoomView => 'RoomView',
      _iz5k10de.ScoreRow => 'ScoreRow',
      _ik4xh9w3.WallItem => 'WallItem',
      _ii7lpg8y.Workout => 'Workout',
      _ => null,
    };
  }

  @override
  String? getClassNameForObject(Object? data) {
    String? className = super.getClassNameForObject(data);
    if (className != null) return className;

    if (data is Map<String, dynamic> && data['__className__'] is String) {
      return (data['__className__'] as String).replaceFirst('lens_vaani.', '');
    }

    switch (data) {
      case _ie3jpg2i.BadInput():
        return 'BadInput';
      case _iz3d9y8x.DialectView():
        return 'DialectView';
      case _iaez1ya7.DialectVote():
        return 'DialectVote';
      case _iy52nuvc.DialectWord():
        return 'DialectWord';
      case _icgkxdce.Find():
        return 'Find';
      case _imuqra0a.Player():
        return 'Player';
      case _i62fl5qk.RoomChanged():
        return 'RoomChanged';
      case _ivhokgt7.RoomView():
        return 'RoomView';
      case _iz5k10de.ScoreRow():
        return 'ScoreRow';
      case _ik4xh9w3.WallItem():
        return 'WallItem';
      case _ii7lpg8y.Workout():
        return 'Workout';
    }
    className = _iais.Protocol().getClassNameForObject(data);
    if (className != null) {
      return className.contains('.')
          ? className
          : 'serverpod_auth_idp.$className';
    }
    className = _iacs.Protocol().getClassNameForObject(data);
    if (className != null) {
      return className.contains('.')
          ? className
          : 'serverpod_auth_core.$className';
    }
    className = _isp.Protocol().getClassNameForObject(data);
    if (className != null) {
      return className.contains('.') ? className : 'serverpod.$className';
    }
    return null;
  }

  @override
  dynamic deserializeByClassName(Map<String, dynamic> data) {
    var dataClassName = data['className'];
    if (dataClassName is! String) {
      return super.deserializeByClassName(data);
    }
    if (dataClassName == 'BadInput') {
      return deserialize<_ie3jpg2i.BadInput>(data['data']);
    }
    if (dataClassName == 'DialectView') {
      return deserialize<_iz3d9y8x.DialectView>(data['data']);
    }
    if (dataClassName == 'DialectVote') {
      return deserialize<_iaez1ya7.DialectVote>(data['data']);
    }
    if (dataClassName == 'DialectWord') {
      return deserialize<_iy52nuvc.DialectWord>(data['data']);
    }
    if (dataClassName == 'Find') {
      return deserialize<_icgkxdce.Find>(data['data']);
    }
    if (dataClassName == 'Player') {
      return deserialize<_imuqra0a.Player>(data['data']);
    }
    if (dataClassName == 'RoomChanged') {
      return deserialize<_i62fl5qk.RoomChanged>(data['data']);
    }
    if (dataClassName == 'RoomView') {
      return deserialize<_ivhokgt7.RoomView>(data['data']);
    }
    if (dataClassName == 'ScoreRow') {
      return deserialize<_iz5k10de.ScoreRow>(data['data']);
    }
    if (dataClassName == 'WallItem') {
      return deserialize<_ik4xh9w3.WallItem>(data['data']);
    }
    if (dataClassName == 'Workout') {
      return deserialize<_ii7lpg8y.Workout>(data['data']);
    }
    if (dataClassName.startsWith('serverpod_auth_idp.')) {
      return _iais.Protocol().deserializeByClassName({
        ...data,
        'className': dataClassName.substring(19),
      });
    }
    if (dataClassName.startsWith('serverpod_auth_core.')) {
      return _iacs.Protocol().deserializeByClassName({
        ...data,
        'className': dataClassName.substring(20),
      });
    }
    if (dataClassName.startsWith('serverpod.')) {
      return _isp.Protocol().deserializeByClassName({
        ...data,
        'className': dataClassName.substring(10),
      });
    }
    return super.deserializeByClassName(data);
  }

  void _registerHostProtocols() {
    _iais.Protocol().registerHostProtocol('lens_vaani', this);
    _iacs.Protocol().registerHostProtocol('lens_vaani', this);
  }

  @override
  _is.Table? getTableForType(Type t) {
    {
      var table = _iais.Protocol().getTableForType(t);
      if (table != null) {
        return table;
      }
    }
    {
      var table = _iacs.Protocol().getTableForType(t);
      if (table != null) {
        return table;
      }
    }
    {
      var table = _isp.Protocol().getTableForType(t);
      if (table != null) {
        return table;
      }
    }
    switch (t) {
      case _iaez1ya7.DialectVote:
        return _iaez1ya7.DialectVote.t;
      case _iy52nuvc.DialectWord:
        return _iy52nuvc.DialectWord.t;
      case _icgkxdce.Find:
        return _icgkxdce.Find.t;
      case _imuqra0a.Player:
        return _imuqra0a.Player.t;
      case _ii7lpg8y.Workout:
        return _ii7lpg8y.Workout.t;
    }
    return null;
  }

  @override
  List<_isp.TableDefinition> getTargetTableDefinitions() =>
      targetTableDefinitions;

  @override
  List<_isp.TableDefinition> getOwnTableDefinitions() => _ownTableDefinitions;

  @override
  String getModuleName() => 'lens_vaani';

  /// Maps any `Record`s known to this [Protocol] to their JSON representation
  ///
  /// Throws in case the record type is not known.
  ///
  /// This method will return `null` (only) for `null` inputs.
  Map<String, dynamic>? mapRecordToJson(Record? record) {
    if (record == null) {
      return null;
    }
    try {
      return _iais.Protocol().mapRecordToJson(record);
    } catch (_) {}
    try {
      return _iacs.Protocol().mapRecordToJson(record);
    } catch (_) {}
    throw Exception('Unsupported record type ${record.runtimeType}');
  }
}
