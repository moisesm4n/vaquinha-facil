import 'package:vaquinha_facil/core/errors/failure.dart';
import 'package:vaquinha_facil/core/errors/result.dart';
import 'package:vaquinha_facil/features/vaquinhas/domain/repositories/vaquinha_repository.dart';

/// Apaga a vaquinha com participantes e pagamentos (RF-10, RN-18).
final class ExcluirVaquinha {
  /// Cria o caso de uso.
  const new(this._repositorio);

  final VaquinhaRepository _repositorio;

  /// Apaga a vaquinha [id].
  Future<Result<void>> call(String id) {
    return protegido(() async {
      if (await _repositorio.porId(id) == null) {
        return const Falha(NaoEncontrado());
      }
      await _repositorio.excluir(id);
      return const Sucesso(null);
    });
  }
}
