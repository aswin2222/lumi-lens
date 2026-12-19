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
import 'package:lens_vaani_client/src/protocol/dialect_view.dart' as _i9o6so8l;
import 'package:serverpod_auth_core_client/serverpod_auth_core_client.dart'
    as _iacc;
import 'package:serverpod_auth_idp_client/serverpod_auth_idp_client.dart'
    as _iaic;
import 'package:serverpod_client/serverpod_client.dart' as _isc;
import 'bad_input.dart' as _ie3jpg2i;
import 'dialect_view.dart' as _iz3d9y8x;
import 'room_view.dart' as _ivhokgt7;
import 'score_row.dart' as _iz5k10de;
import 'wall_item.dart' as _ik4xh9w3;
export 'bad_input.dart';
export 'dialect_view.dart';
export 'room_view.dart';
export 'score_row.dart';
export 'wall_item.dart';
export 'client.dart';

class Protocol extends _isc.SerializationManager
    implements _isc.ProtocolDeserializationProvider {
  Protocol._();

  factory Protocol() => _instance;

  static final Protocol _instance = Protocol._().._registerHostProtocols();

  @override
  _isc.ProtocolDeserialization get deserializationMetadata =>
      _isc.ProtocolDeserialization.cached(
        this,
        types: const [
          _isc.getType<_ie3jpg2i.BadInput>,
          _isc.getType<_iz3d9y8x.DialectView>,
          _isc.getType<_ivhokgt7.RoomView>,
          _isc.getType<_iz5k10de.ScoreRow>,
          _isc.getType<_ik4xh9w3.WallItem>,
          _isc.getType<_ie3jpg2i.BadInput?>,
          _isc.getType<_iz3d9y8x.DialectView?>,
          _isc.getType<_ivhokgt7.RoomView?>,
          _isc.getType<_iz5k10de.ScoreRow?>,
          _isc.getType<_ik4xh9w3.WallItem?>,
          _isc.getType<List<_iz5k10de.ScoreRow>>,
          _isc.getType<List<_ik4xh9w3.WallItem>>,
          _isc.getType<List<_i9o6so8l.DialectView>>,
        ],
        modules: const [
          _iaic.Protocol.new,
          _iacc.Protocol.new,
        ],
        classNames: const [
          'BadInput',
          'DialectView',
          'RoomView',
          'ScoreRow',
          'WallItem',
        ],
      );

  static String? getClassNameFromObjectJson(dynamic data) =>
      _isc.ProtocolDeserialization.readClassName(data);

  @override
  T deserialize<T>(
    dynamic data, [
    Type? t,
  ]) {
    t ??= T;
    final rawDataClassName = _isc.ProtocolDeserialization.readClassName(data);
    final dataClassName = rawDataClassName;
    if (dataClassName != null && dataClassName != getClassNameForType(t)) {
      try {
        return deserializeByClassName({
          'className': dataClassName,
          'data': data,
        });
      } on _isc.DeserializationClassNameNotFoundException catch (_) {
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
    if (t == _ivhokgt7.RoomView) {
      return _ivhokgt7.RoomView.fromJson(data) as T;
    }
    if (t == _iz5k10de.ScoreRow) {
      return _iz5k10de.ScoreRow.fromJson(data) as T;
    }
    if (t == _ik4xh9w3.WallItem) {
      return _ik4xh9w3.WallItem.fromJson(data) as T;
    }
    if (t == _isc.getType<_ie3jpg2i.BadInput?>()) {
      return (data != null ? _ie3jpg2i.BadInput.fromJson(data) : null) as T;
    }
    if (t == _isc.getType<_iz3d9y8x.DialectView?>()) {
      return (data != null ? _iz3d9y8x.DialectView.fromJson(data) : null) as T;
    }
    if (t == _isc.getType<_ivhokgt7.RoomView?>()) {
      return (data != null ? _ivhokgt7.RoomView.fromJson(data) : null) as T;
    }
    if (t == _isc.getType<_iz5k10de.ScoreRow?>()) {
      return (data != null ? _iz5k10de.ScoreRow.fromJson(data) : null) as T;
    }
    if (t == _isc.getType<_ik4xh9w3.WallItem?>()) {
      return (data != null ? _ik4xh9w3.WallItem.fromJson(data) : null) as T;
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
    if (t == List<_i9o6so8l.DialectView>) {
      return (data as List)
              .map((e) => deserialize<_i9o6so8l.DialectView>(e))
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
      } on _isc.DeserializationTypeNotFoundException catch (_) {}
    }

    return super.deserialize<T>(data, t);
  }

  static String? getClassNameForType(Type type) {
    return switch (type) {
      _ie3jpg2i.BadInput => 'BadInput',
      _iz3d9y8x.DialectView => 'DialectView',
      _ivhokgt7.RoomView => 'RoomView',
      _iz5k10de.ScoreRow => 'ScoreRow',
      _ik4xh9w3.WallItem => 'WallItem',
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
      case _ivhokgt7.RoomView():
        return 'RoomView';
      case _iz5k10de.ScoreRow():
        return 'ScoreRow';
      case _ik4xh9w3.WallItem():
        return 'WallItem';
    }
    className = _iaic.Protocol().getClassNameForObject(data);
    if (className != null) {
      return className.contains('.')
          ? className
          : 'serverpod_auth_idp.$className';
    }
    className = _iacc.Protocol().getClassNameForObject(data);
    if (className != null) {
      return className.contains('.')
          ? className
          : 'serverpod_auth_core.$className';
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
    if (dataClassName == 'RoomView') {
      return deserialize<_ivhokgt7.RoomView>(data['data']);
    }
    if (dataClassName == 'ScoreRow') {
      return deserialize<_iz5k10de.ScoreRow>(data['data']);
    }
    if (dataClassName == 'WallItem') {
      return deserialize<_ik4xh9w3.WallItem>(data['data']);
    }
    if (dataClassName.startsWith('serverpod_auth_idp.')) {
      return _iaic.Protocol().deserializeByClassName({
        ...data,
        'className': dataClassName.substring(19),
      });
    }
    if (dataClassName.startsWith('serverpod_auth_core.')) {
      return _iacc.Protocol().deserializeByClassName({
        ...data,
        'className': dataClassName.substring(20),
      });
    }
    return super.deserializeByClassName(data);
  }

  void _registerHostProtocols() {
    _iaic.Protocol().registerHostProtocol('lens_vaani', this);
    _iacc.Protocol().registerHostProtocol('lens_vaani', this);
  }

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
      return _iaic.Protocol().mapRecordToJson(record);
    } catch (_) {}
    try {
      return _iacc.Protocol().mapRecordToJson(record);
    } catch (_) {}
    throw Exception('Unsupported record type ${record.runtimeType}');
  }
}
