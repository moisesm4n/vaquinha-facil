import 'package:flutter_test/flutter_test.dart';
import 'package:vaquinha_facil/core/calendar/calendar_date.dart';
import 'package:vaquinha_facil/core/calendar/clock.dart';

void main() {
  group('CalendarDate', () {
    test('recusa dias que não existem', () {
      expect(() => CalendarDate(2027, 2, 29), throwsArgumentError);
      expect(CalendarDate(2028, 2, 29).dia, 29);
    });

    test('lê e escreve ISO AAAA-MM-DD', () {
      final d = CalendarDate.parse('2027-01-05');
      expect(d, CalendarDate(2027, 1, 5));
      expect(d.toIso(), '2027-01-05');
      expect(d.toString(), '2027-01-05');
      expect(() => CalendarDate.parse('05/01/2027'), throwsFormatException);
      expect(() => CalendarDate.parse('2027-1-5'), throwsFormatException);
    });

    test('formata dd/mm e dd/mm/aaaa (RN-17)', () {
      final d = CalendarDate(2027, 1, 5);
      expect(d.ddMm, '05/01');
      expect(d.ddMmAaaa, '05/01/2027');
    });

    test('soma dias atravessando mês, ano e bissexto', () {
      expect(CalendarDate(2026, 12, 30).addDays(3), CalendarDate(2027, 1, 2));
      expect(CalendarDate(2028, 2, 28).addDays(1), CalendarDate(2028, 2, 29));
      expect(CalendarDate(2027, 1, 2).addDays(-3), CalendarDate(2026, 12, 30));
    });

    test('conta dias sem erro de horário de verão', () {
      // Datas de início e fim de horário de verão em vários países.
      expect(CalendarDate(2027, 3, 29).daysSince(CalendarDate(2027, 3, 27)), 2);
      expect(
        CalendarDate(2027, 11, 8).daysSince(CalendarDate(2027, 10, 30)),
        9,
      );
      expect(CalendarDate(2027, 1, 1).daysSince(CalendarDate(2026, 1, 1)), 365);
    });

    test('compara datas', () {
      final a = CalendarDate(2026, 12, 1);
      final b = CalendarDate(2026, 12, 2);
      expect(a.isBefore(b), isTrue);
      expect(b.isAfter(a), isTrue);
      expect(a.isAfter(a), isFalse);
      expect(a.compareTo(b), lessThan(0));
      expect(CalendarDate(2025, 12, 31).isBefore(a), isTrue);
      expect(CalendarDate(2026, 11, 30).isBefore(a), isTrue);
      expect(menorData(a, b), a);
      expect(maiorData(a, b), b);
      expect({a, CalendarDate(2026, 12, 1)}, hasLength(1));
    });

    test('hoje vem do Clock no fuso do aparelho (RN-17)', () {
      final clock = FixedClock(DateTime(2026, 12, 2, 23, 30));
      expect(CalendarDate.hoje(clock), CalendarDate(2026, 12, 2));
    });

    test('instante UTC vira o dia local', () {
      final instante = DateTime.utc(2026, 12, 2, 12);
      expect(
        CalendarDate.fromDateTime(instante),
        CalendarDate.fromDateTime(instante.toLocal()),
      );
    });

    test('dia da semana', () {
      expect(CalendarDate(2026, 12, 2).diaDaSemana, DateTime.wednesday);
    });
  });
}
