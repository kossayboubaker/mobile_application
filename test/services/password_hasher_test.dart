import 'dart:convert';

import 'package:bcrypt/bcrypt.dart';
import 'package:crypto/crypto.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:projetmobile/services/password_hasher.dart';

void main() {
  group('PasswordHasher', () {
    test('hashes with a unique bcrypt salt and verifies the password', () {
      final firstHash = PasswordHasher.hash('correct horse battery staple');
      final secondHash = PasswordHasher.hash('correct horse battery staple');

      expect(firstHash, isNot(secondHash));
      expect(
        PasswordHasher.verify('correct horse battery staple', firstHash),
        isTrue,
      );
      expect(PasswordHasher.verify('wrong password', firstHash), isFalse);
      expect(PasswordHasher.needsRehash(firstHash), isFalse);
    });

    test('verifies legacy fixed-salt hashes and marks them for upgrade', () {
      const password = 'legacy-password';
      final legacyHash = sha256
          .convert(utf8.encode('sport_energy_salt_v1$password'))
          .toString();

      expect(PasswordHasher.verify(password, legacyHash), isTrue);
      expect(PasswordHasher.verify('incorrect', legacyHash), isFalse);
      expect(PasswordHasher.needsRehash(legacyHash), isTrue);

      final upgradedHash = PasswordHasher.hash(password);
      expect(PasswordHasher.verify(password, upgradedHash), isTrue);
      expect(PasswordHasher.needsRehash(upgradedHash), isFalse);
    });

    test('requests rehash for bcrypt hashes below the current work factor', () {
      final lowCostHash = BCrypt.hashpw(
        'password',
        BCrypt.gensalt(logRounds: PasswordHasher.bcryptRounds - 1),
      );

      expect(PasswordHasher.verify('password', lowCostHash), isTrue);
      expect(PasswordHasher.needsRehash(lowCostHash), isTrue);
    });

    test('rejects passwords longer than bcrypt supports', () {
      expect(PasswordHasher.supportsPasswordLength('a' * 72), isTrue);
      expect(PasswordHasher.supportsPasswordLength('a' * 73), isFalse);
      expect(() => PasswordHasher.hash('a' * 73), throwsArgumentError);
    });
  });
}
