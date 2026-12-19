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

abstract class DialectView
    implements _isc.SerializableModel, _isc.ProtocolSerialization {
  DialectView._({
    required this.id,
    required this.word,
    required this.district,
    required this.votes,
    required this.voted,
  });

  factory DialectView({
    required int id,
    required String word,
    required String district,
    required int votes,
    required bool voted,
  }) = _DialectViewImpl;

  factory DialectView.fromJson(Map<String, dynamic> jsonSerialization) {
    return DialectView(
      id: jsonSerialization['id'] as int,
      word: jsonSerialization['word'] as String,
      district: jsonSerialization['district'] as String,
      votes: jsonSerialization['votes'] as int,
      voted: _isc.BoolJsonExtension.fromJson(jsonSerialization['voted']),
    );
  }

  int id;

  String word;

  String district;

  int votes;

  bool voted;

  /// Returns a shallow copy of this [DialectView]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  DialectView copyWith({
    int? id,
    String? word,
    String? district,
    int? votes,
    bool? voted,
  });
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'DialectView',
      'id': id,
      'word': word,
      'district': district,
      'votes': votes,
      'voted': voted,
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {
      '__className__': 'DialectView',
      'id': id,
      'word': word,
      'district': district,
      'votes': votes,
      'voted': voted,
    };
  }

  @override
  String toString() {
    return _isc.SerializationManager.encode(this);
  }
}

class _DialectViewImpl extends DialectView {
  _DialectViewImpl({
    required int id,
    required String word,
    required String district,
    required int votes,
    required bool voted,
  }) : super._(
         id: id,
         word: word,
         district: district,
         votes: votes,
         voted: voted,
       );

  /// Returns a shallow copy of this [DialectView]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  @override
  DialectView copyWith({
    int? id,
    String? word,
    String? district,
    int? votes,
    bool? voted,
  }) {
    return DialectView(
      id: id ?? this.id,
      word: word ?? this.word,
      district: district ?? this.district,
      votes: votes ?? this.votes,
      voted: voted ?? this.voted,
    );
  }
}
