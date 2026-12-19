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
import 'package:serverpod_client/serverpod_client.dart' as _isc;

/// One line on the leaderboard.
abstract class ScoreRow
    implements _isc.SerializableModel, _isc.ProtocolSerialization {
  ScoreRow._({
    required this.nickname,
    required this.points,
    required this.reps,
    required this.finds,
    required this.me,
  });

  factory ScoreRow({
    required String nickname,
    required int points,
    required int reps,
    required int finds,
    required bool me,
  }) = _ScoreRowImpl;

  factory ScoreRow.fromJson(Map<String, dynamic> jsonSerialization) {
    return ScoreRow(
      nickname: jsonSerialization['nickname'] as String,
      points: jsonSerialization['points'] as int,
      reps: jsonSerialization['reps'] as int,
      finds: jsonSerialization['finds'] as int,
      me: _isc.BoolJsonExtension.fromJson(jsonSerialization['me']),
    );
  }

  String nickname;

  int points;

  int reps;

  int finds;

  bool me;

  /// Returns a shallow copy of this [ScoreRow]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  ScoreRow copyWith({
    String? nickname,
    int? points,
    int? reps,
    int? finds,
    bool? me,
  });
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'ScoreRow',
      'nickname': nickname,
      'points': points,
      'reps': reps,
      'finds': finds,
      'me': me,
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {
      '__className__': 'ScoreRow',
      'nickname': nickname,
      'points': points,
      'reps': reps,
      'finds': finds,
      'me': me,
    };
  }

  @override
  String toString() {
    return _isc.SerializationManager.encode(this);
  }
}

class _ScoreRowImpl extends ScoreRow {
  _ScoreRowImpl({
    required String nickname,
    required int points,
    required int reps,
    required int finds,
    required bool me,
  }) : super._(
         nickname: nickname,
         points: points,
         reps: reps,
         finds: finds,
         me: me,
       );

  /// Returns a shallow copy of this [ScoreRow]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  @override
  ScoreRow copyWith({
    String? nickname,
    int? points,
    int? reps,
    int? finds,
    bool? me,
  }) {
    return ScoreRow(
      nickname: nickname ?? this.nickname,
      points: points ?? this.points,
      reps: reps ?? this.reps,
      finds: finds ?? this.finds,
      me: me ?? this.me,
    );
  }
}
