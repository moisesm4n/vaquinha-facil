import 'package:flutter_test/flutter_test.dart';
import 'package:vaquinha_facil/core/money/money.dart';

void main() {
  group('Money', () {
    test('formata em reais com milhar e centavos', () {
      expect(const Money(1000).formatado, r'R$ 10,00');
      expect(const Money(5).semSimbolo, '0,05');
      expect(const Money(123456).semSimbolo, '1.234,56');
      expect(const Money(100000000).semSimbolo, '1.000.000,00');
      expect(const Money(-150).semSimbolo, '-1,50');
      expect(const Money(1000).toString(), r'R$ 10,00');
    });

    test('lê o que a pessoa digita', () {
      expect(Money.tryParse('10'), const Money(1000));
      expect(Money.tryParse('10,5'), const Money(1050));
      expect(Money.tryParse('10,05'), const Money(1005));
      expect(Money.tryParse(r'R$ 1.234,56'), const Money(123456));
      expect(Money.tryParse(' 0,99 '), const Money(99));
    });

    test('recusa texto que não é valor', () {
      for (final t in ['', 'abc', '10,555', '1.23', '10.5', '-5', '1,2,3']) {
        expect(Money.tryParse(t), isNull, reason: t);
      }
    });

    test('soma, multiplica e compara', () {
      expect(const Money(150) + const Money(50), const Money(200));
      expect(const Money(150) * 3, const Money(450));
      expect(Money.zero.positivo, isFalse);
      expect(const Money(1).positivo, isTrue);
      expect(const Money(1).compareTo(const Money(2)), lessThan(0));
    });
  });
}
