import 'dart:convert';

import 'package:bcrypt/bcrypt.dart';
import 'package:crypto/crypto.dart';

class PasswordHasher {
  static const int bcryptRounds = 12;
  static const String _legacySalt = 'sport_energy_salt_v1';
  static final RegExp _bcryptHashPattern = RegExp(
    r'^\$2[aby]\$(\d{2})\$[./A-Za-z0-9]{53}$',
  );
  static final RegExp _legacyHashPattern = RegExp(r'^[a-f0-9]{64}$');

  static bool supportsPasswordLength(String password) =>
      utf8.encode(password).length <= 72;

  static String hash(String password) {
    if (!supportsPasswordLength(password)) {
      throw ArgumentError('Le mot de passe dépasse la limite de 72 octets.');
    }

    return BCrypt.hashpw(password, BCrypt.gensalt(logRounds: bcryptRounds));
  }

  static bool verify(String password, String storedHash) {
    final bcryptMatch = _bcryptHashPattern.firstMatch(storedHash);
    if (bcryptMatch != null) {
      final rounds = int.parse(bcryptMatch.group(1)!);
      if (rounds < 4 || rounds > 31 || !supportsPasswordLength(password)) {
        return false;
      }

      return _constantTimeEquals(
        BCrypt.hashpw(password, storedHash),
        storedHash,
      );
    }

    if (_legacyHashPattern.hasMatch(storedHash)) {
      final legacyHash = sha256
          .convert(utf8.encode('$_legacySalt$password'))
          .toString();
      return _constantTimeEquals(legacyHash, storedHash);
    }

    return false;
  }

  static bool needsRehash(String storedHash) {
    if (_legacyHashPattern.hasMatch(storedHash)) return true;

    final bcryptMatch = _bcryptHashPattern.firstMatch(storedHash);
    if (bcryptMatch == null) return false;

    final rounds = int.tryParse(bcryptMatch.group(1)!);
    return rounds == null || rounds < bcryptRounds;
  }

  static bool _constantTimeEquals(String first, String second) {
    if (first.length != second.length) return false;

    var difference = 0;
    for (var index = 0; index < first.length; index++) {
      difference |= first.codeUnitAt(index) ^ second.codeUnitAt(index);
    }
    return difference == 0;
  }
}
