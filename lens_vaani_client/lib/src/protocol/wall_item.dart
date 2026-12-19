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

/// One photo on the room's shared wall.
abstract class WallItem
    implements _isc.SerializableModel, _isc.ProtocolSerialization {
  WallItem._({
    required this.id,
    required this.nickname,
    required this.label,
    required this.word,
    required this.lang,
    required this.createdAt,
    required this.mine,
  });

  factory WallItem({
    required int id,
    required String nickname,
    required String label,
    required String word,
    required String lang,
    required DateTime createdAt,
    required bool mine,
  }) = _WallItemImpl;

  factory WallItem.fromJson(Map<String, dynamic> jsonSerialization) {
    return WallItem(
      id: jsonSerialization['id'] as int,
      nickname: jsonSerialization['nickname'] as String,
      label: jsonSerialization['label'] as String,
      word: jsonSerialization['word'] as String,
      lang: jsonSerialization['lang'] as String,
      createdAt: _isc.DateTimeJsonExtension.fromJson(
        jsonSerialization['createdAt'],
      ),
      mine: _isc.BoolJsonExtension.fromJson(jsonSerialization['mine']),
    );
  }

  int id;

  String nickname;

  String label;

  String word;

  String lang;

  DateTime createdAt;

  bool mine;

  /// Returns a shallow copy of this [WallItem]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  WallItem copyWith({
    int? id,
    String? nickname,
    String? label,
    String? word,
    String? lang,
    DateTime? createdAt,
    bool? mine,
  });
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'WallItem',
      'id': id,
      'nickname': nickname,
      'label': label,
      'word': word,
      'lang': lang,
      'createdAt': createdAt.toJson(),
      'mine': mine,
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {
      '__className__': 'WallItem',
      'id': id,
      'nickname': nickname,
      'label': label,
      'word': word,
      'lang': lang,
      'createdAt': createdAt.toJson(),
      'mine': mine,
    };
  }

  @override
  String toString() {
    return _isc.SerializationManager.encode(this);
  }
}

class _WallItemImpl extends WallItem {
  _WallItemImpl({
    required int id,
    required String nickname,
    required String label,
    required String word,
    required String lang,
    required DateTime createdAt,
    required bool mine,
  }) : super._(
         id: id,
         nickname: nickname,
         label: label,
         word: word,
         lang: lang,
         createdAt: createdAt,
         mine: mine,
       );

  /// Returns a shallow copy of this [WallItem]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  @override
  WallItem copyWith({
    int? id,
    String? nickname,
    String? label,
    String? word,
    String? lang,
    DateTime? createdAt,
    bool? mine,
  }) {
    return WallItem(
      id: id ?? this.id,
      nickname: nickname ?? this.nickname,
      label: label ?? this.label,
      word: word ?? this.word,
      lang: lang ?? this.lang,
      createdAt: createdAt ?? this.createdAt,
      mine: mine ?? this.mine,
    );
  }
}
