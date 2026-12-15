import 'package:vaquinha_facil/core/calendar/calendar_date.dart';
import 'package:vaquinha_facil/core/calendar/clock.dart';
import 'package:vaquinha_facil/core/errors/failure.dart';
import 'package:vaquinha_facil/core/errors/result.dart';
import 'package:vaquinha_facil/features/pagamentos/domain/repositories/pagamento_repository.dart';
import 'package:vaquinha_facil/features/participantes/domain/entities/formulario_participante.dart';
import 'package:vaquinha_facil/features/participantes/domain/entities/limites_entrada.dart';
import 'package:vaquinha_facil/features/participantes/domain/entities/participante.dart';
import 'package:vaquinha_facil/features/participantes/domain/repositories/participante_repository.dart';
import 'package:vaquinha_facil/features/vaquinhas/domain/repositories/vaquinha_repository.dart';

/// Edita nome, telefone e data de entrada de um participante (RF-17).
final class EditarParticipante {
  /// Cria o caso de uso.
  const new(
    this._participantes,
    this._vaquinhas,
    this._pagamentos,
    this._clock,
  );

  final ParticipanteRepository _participantes;
  final VaquinhaRepository _vaquinhas;
  final PagamentoRepository _pagamentos;
  final Clock _clock;

  /// Aplica o [formulario] ao participante [id] (telefone repetido: RF-19).
  ///
  /// A entrada nova não passa de hoje, da saída nem do primeiro período pago.
  Future<Result<Participante>> call(
    String id,
    FormularioParticipante formulario, {
    bool confirmarDuplicado = false,
  }) {
    return protegido(() async {
      final atual = await _participantes.porId(id);
      if (atual == null) return const Falha(NaoEncontrado());

      final (:telefone, :erros) = formulario.validar();
      final entrada = formulario.entradaEm ?? atual.entradaEm;
      // Só confere a data que mudou: a gravada já valia quando foi escolhida.
      if (entrada != atual.entradaEm) {
        final vaquinha = await _vaquinhas.porId(atual.vaquinhaId);
        if (vaquinha == null) return const Falha(NaoEncontrado());
        final limites = LimitesEntrada.calcular(
          vaquinha: vaquinha,
          hoje: CalendarDate.hoje(_clock),
          participante: atual,
          pagamentos: await _pagamentos.doParticipante(id),
        );
        if (limites.validar(entrada) case final erro?) erros.add(erro);
      }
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
        entradaEm: entrada,
      );
      await _participantes.salvar(editado);
      return Sucesso(editado);
    });
  }
}
