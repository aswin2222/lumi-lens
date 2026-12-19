import 'package:serverpod/serverpod.dart';
import 'package:serverpod_auth_idp_server/core.dart';

import '../generated/protocol.dart';

/// The signed-in player. Endpoints never take a user id from the phone.
UuidValue me(Session session) => session.authenticated!.authUserId;

/// Trims [text] and refuses it when it is empty or too long.
String clean(String text, String what, int max) {
  final t = text.replaceAll(RegExp(r'\s+'), ' ').trim();
  if (t.isEmpty || t.length > max) {
    throw BadInput(message: 'Please check the $what.');
  }
  return t;
}

/// Room codes are 3 to 12 letters or numbers, and capitals do not matter.
String cleanRoom(String room) {
  final r = room.trim().toUpperCase();
  if (!RegExp(r'^[A-Z0-9]{3,12}$').hasMatch(r)) {
    throw BadInput(message: 'A room code has 3 to 12 letters or numbers.');
  }
  return r;
}

const languages = {'en', 'te', 'hi', 'ta'};

String cleanLang(String lang) => languages.contains(lang)
    ? lang
    : throw BadInput(message: 'Unknown language.');
