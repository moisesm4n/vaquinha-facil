import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:vaquinha_facil/core/stream/switch_map.dart';

void main() {
  test('troca para o novo stream e larga o anterior', () async {
    final externa = StreamController<int>();
    final internas = <int, StreamController<String>>{};
    final recebidos = <String>[];
    final sub = externa.stream
        .switchMap((n) => (internas[n] = StreamController<String>()).stream)
        .listen(recebidos.add);

    externa.add(1);
    await Future<void>.delayed(Duration.zero);
    internas[1]!.add('a1');
    externa.add(2);
    await Future<void>.delayed(Duration.zero);
    internas[1]!.add('a2'); // descartado
    internas[2]!.add('b1');
    await Future<void>.delayed(Duration.zero);

    expect(recebidos, ['a1', 'b1']);
    expect(internas[1]!.hasListener, isFalse);
    await sub.cancel();
    expect(internas[2]!.hasListener, isFalse);
    await externa.close();
  });

  test('termina quando os dois terminam e repassa erros', () async {
    final eventos = await Stream.fromIterable([1, 2])
        .switchMap((n) => Stream.fromIterable(['$n']))
        .toList();
    expect(eventos, ['1', '2']);

    final erro = Stream<int>.error(StateError('x')).switchMap(Stream.value);
    await expectLater(erro, emitsError(isStateError));

    final erroInterno = Stream.value(1)
        .switchMap((_) => Stream<int>.error(StateError('y')));
    await expectLater(erroInterno, emitsError(isStateError));
  });

  test('pausa e retoma os dois streams', () async {
    final externa = StreamController<int>();
    final interna = StreamController<int>();
    final sub = externa.stream.switchMap((_) => interna.stream).listen((_) {});
    externa.add(1);
    await Future<void>.delayed(Duration.zero);
    sub.pause();
    expect(externa.isPaused, isTrue);
    expect(interna.isPaused, isTrue);
    sub.resume();
    expect(externa.isPaused, isFalse);
    await sub.cancel();
    await externa.close();
    await interna.close();
  });

  group('primeiro', () {
    test('completa sem esperar o cancelamento', () async {
      final cancelou = Completer<void>();
      final c = StreamController<int>(onCancel: () => cancelou.future);
      final valor = c.stream.primeiro();
      c
        ..add(1)
        ..add(2);
      expect(await valor, 1);
      expect(cancelou.isCompleted, isFalse);
      cancelou.complete();
    });

    test('repassa erro e reclama de stream vazio', () async {
      expect(Stream<int>.error(StateError('x')).primeiro(), throwsStateError);
      expect(const Stream<int>.empty().primeiro(), throwsStateError);
    });
  });
}
