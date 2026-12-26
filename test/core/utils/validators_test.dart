import 'package:flutter_test/flutter_test.dart';
import 'package:kandit/core/utils/validators.dart';

void main() {
  group('KanditValidators', () {
    test('validates email addresses', () {
      expect(KanditValidators.email(''), isNotNull);
      expect(KanditValidators.email('invalid-email'), isNotNull);
      expect(KanditValidators.email('user@kandit.app'), isNull);
    });

    test('validates signup password length and login password presence', () {
      expect(KanditValidators.password(''), isNotNull);
      expect(KanditValidators.password('1234567'), isNotNull);
      expect(KanditValidators.password('12345678'), isNull);

      expect(KanditValidators.loginPassword(''), isNotNull);
      expect(KanditValidators.loginPassword('abc'), isNull);
    });

    test('validates confirmPassword matches original password', () {
      expect(KanditValidators.confirmPassword('', 'secret12'), isNotNull);
      expect(
        KanditValidators.confirmPassword('different', 'secret12'),
        isNotNull,
      );
      expect(KanditValidators.confirmPassword('secret12', 'secret12'), isNull);
    });

    test('validates fullName and optionalPhone', () {
      expect(KanditValidators.fullName(''), isNotNull);
      expect(KanditValidators.fullName('A'), isNotNull);
      expect(KanditValidators.fullName('Alex Rivera'), isNull);

      expect(KanditValidators.optionalPhone(''), isNull);
      expect(KanditValidators.optionalPhone('abc'), isNotNull);
      expect(KanditValidators.optionalPhone('+1 555-234-5678'), isNull);
    });
  });
}
