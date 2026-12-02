import 'package:flutter_test/flutter_test.dart';
import 'package:vaquinha_facil/core/calendar/clock.dart';

void main() {
  group('FixedClock', () {
    test('devolve o instante dado e pode avançar', () {
      final clock = FixedClock(DateTime(2026, 12, 1, 9));
      expect(clock.now(), DateTime(2026, 12, 1, 9));

      clock.instante = DateTime(2026, 12, 2);
      expect(clock.now(), DateTime(2026, 12, 2));
    });
  });

  group('SystemClock', () {
    test('acompanha o relógio do aparelho', () {
      final antes = DateTime.now();
      final agora = const SystemClock().now();
      expect(agora.isBefore(antes), isFalse);
      expect(agora.difference(antes), lessThan(const Duration(seconds: 1)));
    });
  });
}
