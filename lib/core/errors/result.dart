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
