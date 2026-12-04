import 'dart:async';

import 'package:vaquinha_facil/core/calendar/calendar_date.dart';
import 'package:vaquinha_facil/core/calendar/clock.dart';

/// Emite hoje ao ouvir e de novo a cada meia-noite local, pelo [clock].
///
/// Os casos de uso que observam o banco recalculam o período com ele, para
/// a virada do dia não deixar a tela no período anterior.
Stream<CalendarDate> observarDias(Clock clock) {
  late StreamController<CalendarDate> controller;
  Timer? timer;
  CalendarDate? ultimo;

  void emitir() {
    final hoje = CalendarDate.hoje(clock);
    if (hoje != ultimo) {
      ultimo = hoje;
      controller.add(hoje);
    }
  }

  void agendar() {
    final agora = clock.now();
    final amanha = DateTime(agora.year, agora.month, agora.day + 1);
    timer = Timer(amanha.difference(agora), () {
      emitir();
      agendar();
    });
  }

  controller = StreamController<CalendarDate>(
    onListen: () {
      emitir();
      agendar();
    },
    onPause: () => timer?.cancel(),
    onResume: () {
      emitir();
      agendar();
    },
    onCancel: () => timer?.cancel(),
  );
  return controller.stream;
}
