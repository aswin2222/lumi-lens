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
import 'package:lens_vaani_client/src/protocol/protocol.dart' as _i7pcwuyy;
import 'package:serverpod_client/serverpod_client.dart' as _isc;
import 'score_row.dart' as _iz5k10de;
import 'wall_item.dart' as _ik4xh9w3;

/// Everything a room shows. Sent again each time something changes.
abstract class RoomView
    implements _isc.SerializableModel, _isc.ProtocolSerialization {
  RoomView._({
    required this.scores,
    required this.wall,
  });

  factory RoomView({
    required List<_iz5k10de.ScoreRow> scores,
    required List<_ik4xh9w3.WallItem> wall,
  }) = _RoomViewImpl;

  factory RoomView.fromJson(Map<String, dynamic> jsonSerialization) {
    return RoomView(
      scores: _i7pcwuyy.Protocol().deserialize<List<_iz5k10de.ScoreRow>>(
        jsonSerialization['scores'],
      ),
      wall: _i7pcwuyy.Protocol().deserialize<List<_ik4xh9w3.WallItem>>(
        jsonSerialization['wall'],
      ),
    );
  }

  List<_iz5k10de.ScoreRow> scores;

  List<_ik4xh9w3.WallItem> wall;

  /// Returns a shallow copy of this [RoomView]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  RoomView copyWith({
    List<_iz5k10de.ScoreRow>? scores,
    List<_ik4xh9w3.WallItem>? wall,
  });
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'RoomView',
      'scores': scores.toJson(valueToJson: (v) => v.toJson()),
      'wall': wall.toJson(valueToJson: (v) => v.toJson()),
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {
      '__className__': 'RoomView',
      'scores': scores.toJson(valueToJson: (v) => v.toJsonForProtocol()),
      'wall': wall.toJson(valueToJson: (v) => v.toJsonForProtocol()),
    };
  }

  @override
  String toString() {
    return _isc.SerializationManager.encode(this);
  }
}

class _RoomViewImpl extends RoomView {
  _RoomViewImpl({
    required List<_iz5k10de.ScoreRow> scores,
    required List<_ik4xh9w3.WallItem> wall,
  }) : super._(
         scores: scores,
         wall: wall,
       );

  /// Returns a shallow copy of this [RoomView]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  @override
  RoomView copyWith({
    List<_iz5k10de.ScoreRow>? scores,
    List<_ik4xh9w3.WallItem>? wall,
  }) {
    return RoomView(
      scores: scores ?? this.scores.map((e0) => e0.copyWith()).toList(),
      wall: wall ?? this.wall.map((e0) => e0.copyWith()).toList(),
    );
  }
}
