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
import 'package:serverpod/serverpod.dart' as _is;

/// Tells open leaderboards to refresh.
abstract class RoomChanged
    implements _is.SerializableModel, _is.ProtocolSerialization {
  RoomChanged._({required this.room});

  factory RoomChanged({required String room}) = _RoomChangedImpl;

  factory RoomChanged.fromJson(Map<String, dynamic> jsonSerialization) {
    return RoomChanged(room: jsonSerialization['room'] as String);
  }

  String room;

  /// Returns a shallow copy of this [RoomChanged]
  /// with some or all fields replaced by the given arguments.
  @_is.useResult
  RoomChanged copyWith({String? room});
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'RoomChanged',
      'room': room,
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {};
  }

  @override
  String toString() {
    return _is.SerializationManager.encode(this);
  }
}

class _RoomChangedImpl extends RoomChanged {
  _RoomChangedImpl({required String room}) : super._(room: room);

  /// Returns a shallow copy of this [RoomChanged]
  /// with some or all fields replaced by the given arguments.
  @_is.useResult
  @override
  RoomChanged copyWith({String? room}) {
    return RoomChanged(room: room ?? this.room);
  }
}
