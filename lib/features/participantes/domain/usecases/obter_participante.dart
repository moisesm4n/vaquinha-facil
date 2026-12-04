import 'package:vaquinha_facil/core/errors/failure.dart';
import 'package:vaquinha_facil/core/errors/result.dart';
import 'package:vaquinha_facil/features/participantes/domain/entities/participante.dart';
import 'package:vaquinha_facil/features/participantes/domain/repositories/participante_repository.dart';

/// Lê o participante que vai ser editado (RF-17).
final class ObterParticipante {
  /// Cria o caso de uso.
  const new(this._repositorio);

  final ParticipanteRepository _repositorio;

  /// Participante [id].
  Future<Result<Participante>> call(String id) {
    return protegido(() async {
      final participante = await _repositorio.porId(id);
      if (participante == null) return const Falha(NaoEncontrado());
      return Sucesso(participante);
    });
  }
}
