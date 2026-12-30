import 'package:cornercut/data/repositories/profile_repository.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('validateUsernameFormat', () {
    test('accepts valid handles and optional blank when allowed', () {
      expect(validateUsernameFormat(''), isNull);
      expect(validateUsernameFormat('   '), isNull);
      expect(validateUsernameFormat('megaskew'), isNull);
      expect(validateUsernameFormat('@sub.10_cuber'), isNull);
      expect(validateUsernameFormat('abc'), isNull);
      expect(validateUsernameFormat('a' * 20), isNull);
    });

    test('rejects invalid length, characters, dots, and reserved names', () {
      expect(validateUsernameFormat('', allowEmpty: false), isNotNull);
      expect(validateUsernameFormat('ab'), isNotNull);
      expect(validateUsernameFormat('a' * 21), isNotNull);
      expect(validateUsernameFormat('bad name'), isNotNull);
      expect(validateUsernameFormat('bad-name'), isNotNull);
      expect(validateUsernameFormat('.leading'), isNotNull);
      expect(validateUsernameFormat('trailing.'), isNotNull);
      expect(validateUsernameFormat('double..dot'), isNotNull);
      expect(validateUsernameFormat('admin'), isNotNull);
      expect(validateUsernameFormat('CornerCut'), isNotNull);
    });
  });
}
