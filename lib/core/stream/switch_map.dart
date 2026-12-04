import 'dart:async';

/// Operadores de stream usados pelos casos de uso que observam o banco.
extension SwitchMap<T> on Stream<T> {
  /// Para cada evento, troca para o stream de [criar] e larga o anterior.
  Stream<R> switchMap<R>(Stream<R> Function(T valor) criar) {
    late StreamController<R> controller;
    StreamSubscription<T>? externa;
    StreamSubscription<R>? interna;
    var externaTerminou = false;

    controller = StreamController<R>(
      onListen: () {
        externa = listen(
          (valor) {
            unawaited(interna?.cancel());
            interna = criar(valor).listen(
              controller.add,
              onError: controller.addError,
              onDone: () {
                interna = null;
                if (externaTerminou) unawaited(controller.close());
              },
            );
          },
          onError: controller.addError,
          onDone: () {
            externaTerminou = true;
            if (interna == null) unawaited(controller.close());
          },
        );
      },
      onPause: () {
        externa?.pause();
        interna?.pause();
      },
      onResume: () {
        externa?.resume();
        interna?.resume();
      },
      // Cancela os dois na hora: timers do stream externo não sobram.
      onCancel: () async {
        final pendentes = [interna?.cancel(), externa?.cancel()];
        await Future.wait(pendentes.nonNulls);
      },
    );
    return controller.stream;
  }
}
