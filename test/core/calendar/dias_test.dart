import 'dart:async';

import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vaquinha_facil/core/calendar/calendar_date.dart';
import 'package:vaquinha_facil/core/calendar/clock.dart';
import 'package:vaquinha_facil/core/calendar/dias.dart';

void main() {
  test('emite hoje e de novo à meia-noite', () {
    fakeAsync((async) {
      final clock = FixedClock(DateTime(2026, 12, 6, 23));
      final dias = <CalendarDate>[];
      final sub = observarDias(clock).listen(dias.add);
      async.flushMicrotasks();
      expect(dias, [CalendarDate(2026, 12, 6)]);

      async.elapse(const Duration(minutes: 59));
      expect(dias, hasLength(1));

      clock.instante = DateTime(2026, 12, 7);
      async.elapse(const Duration(minutes: 1));
      expect(dias, [CalendarDate(2026, 12, 6), CalendarDate(2026, 12, 7)]);

      clock.instante = DateTime(2026, 12, 8);
      async.elapse(const Duration(days: 1));
      expect(dias.last, CalendarDate(2026, 12, 8));
      unawaited(sub.cancel());
      expect(async.pendingTimers, isEmpty);
    });
  });

  test('não repete o dia se o relógio não mudou; pausa sem timer', () {
    fakeAsync((async) {
      final clock = FixedClock(DateTime(2026, 12, 6, 12));
      final dias = <CalendarDate>[];
      final sub = observarDias(clock).listen(dias.add);
      async.elapse(const Duration(days: 2));
      expect(dias, hasLength(1));

      sub.pause();
      expect(async.pendingTimers, isEmpty);
      clock.instante = DateTime(2026, 12, 9, 8);
      sub.resume();
      async.flushMicrotasks();
      expect(dias.last, CalendarDate(2026, 12, 9));
      unawaited(sub.cancel());
    });
  });
}
