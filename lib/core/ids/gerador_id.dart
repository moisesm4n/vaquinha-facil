import 'package:uuid/uuid.dart';

/// Gera os identificadores das entidades; injetável para testes.
abstract interface class GeradorId {
  /// Novo identificador único.
  String novo();
}

/// [GeradorId] de produção, com UUID v4.
final class UuidGeradorId implements GeradorId {
  /// Cria o gerador.
  const new();

  static const _uuid = Uuid();

  @override
  String novo() => _uuid.v4();
}
