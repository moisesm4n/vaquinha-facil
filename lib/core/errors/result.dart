import 'dart:async';

import 'package:vaquinha_facil/core/errors/error_reporter.dart';
import 'package:vaquinha_facil/core/errors/failure.dart';

/// Resultado de um caso de uso: [Sucesso] com o valor ou [Falha].
sealed class Result<T> {
  const new();

  /// Valor do sucesso, ou `null` na falha.
  T? get valorOuNulo => switch (this) {
    Sucesso(:final valor) => valor,
    Falha() => null,
  };

  /// Falha, ou `null` no sucesso.
  Failure? get falhaOuNula => switch (this) {
    Sucesso() => null,
    Falha(:final failure) => failure,
  };
}

/// Operação concluída com [valor].
final class Sucesso<T> extends Result<T> {
  /// Cria o sucesso.
  const new(this.valor);

  /// Valor produzido.
  final T valor;
}

/// Operação recusada ou com erro.
final class Falha<T> extends Result<T> {
  /// Cria a falha.
  const new(this.failure);

  /// Motivo.
  final Failure failure;
}

/// Roda [operacao] e converte qualquer exceção em [ErroInesperado].
///
/// Erros do banco ou dado corrompido nunca escapam do [Result] (SDD 10.1).
Future<Result<T>> protegido<T>(Future<Result<T>> Function() operacao) async {
  try {
    return await operacao();
  } on Object catch (erro, stack) {
    Erros.registrar(erro, stack);
    return Falha(ErroInesperado(erro, stack));
  }
}

/// Converte os erros de um stream de [Result] em [ErroInesperado].
extension ProtegerStream<T> on Stream<Result<T>> {
  /// Emite `Falha(ErroInesperado)` no lugar de cada erro e segue ouvindo.
  Stream<Result<T>> protegido() => transform(
    StreamTransformer.fromHandlers(
      handleError: (erro, stack, sink) {
        Erros.registrar(erro, stack);
        sink.add(Falha(ErroInesperado(erro, stack)));
      },
    ),
  );
}
