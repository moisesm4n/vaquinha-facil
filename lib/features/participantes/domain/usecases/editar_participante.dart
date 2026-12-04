import 'package:vaquinha_facil/core/errors/failure.dart';
import 'package:vaquinha_facil/core/errors/result.dart';
import 'package:vaquinha_facil/features/participantes/domain/entities/formulario_participante.dart';
import 'package:vaquinha_facil/features/participantes/domain/entities/participante.dart';
import 'package:vaquinha_facil/features/participantes/domain/repositories/participante_repository.dart';

/// Edita nome e telefone de um participante (RF-17).
final class EditarParticipante {
  /// Cria o caso de uso.
  const new(this._participantes);

  final ParticipanteRepository _participantes;

  /// Aplica o [formulario] ao participante [id] (telefone repetido: RF-19).
  Future<Result<Participante>> call(
    String id,
    FormularioParticipante formulario, {
    bool confirmarDuplicado = false,
  }) {
    return protegido(() async {
      final atual = await _participantes.porId(id);
      if (atual == null) return const Falha(NaoEncontrado());

      final (:telefone, :erros) = formulario.validar();
      if (erros.isNotEmpty) return Falha(Validacao(erros));

      if (!confirmarDuplicado && telefone != atual.telefone) {
        final outro = await _participantes.ativoComTelefone(
          atual.vaquinhaId,
          telefone!,
          excetoId: id,
        );
        if (outro != null) return Falha(TelefoneDuplicado(outro.nome));
      }

      final editado = atual.copyWith(
        nome: formulario.nomeLimpo,
        telefone: telefone,
      );
      await _participantes.salvar(editado);
      return Sucesso(editado);
    });
  }
}
