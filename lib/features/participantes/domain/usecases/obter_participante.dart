import 'package:vaquinha_facil/core/calendar/calendar_date.dart';
import 'package:vaquinha_facil/core/calendar/clock.dart';
import 'package:vaquinha_facil/core/errors/failure.dart';
import 'package:vaquinha_facil/core/errors/result.dart';
import 'package:vaquinha_facil/features/pagamentos/domain/repositories/pagamento_repository.dart';
import 'package:vaquinha_facil/features/participantes/domain/entities/limites_entrada.dart';
import 'package:vaquinha_facil/features/participantes/domain/entities/participante.dart';
import 'package:vaquinha_facil/features/participantes/domain/repositories/participante_repository.dart';
import 'package:vaquinha_facil/features/vaquinhas/domain/repositories/vaquinha_repository.dart';

/// Participante em edição e as datas aceitas para a entrada dele.
typedef ParticipanteEmEdicao = ({
  Participante participante,
  LimitesEntrada limites,
});

/// Lê o participante que vai ser editado (RF-17).
final class ObterParticipante {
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

  /// Participante [id], com os limites da data de entrada.
  Future<Result<ParticipanteEmEdicao>> call(String id) {
    return protegido(() async {
      final participante = await _participantes.porId(id);
      if (participante == null) return const Falha(NaoEncontrado());
      final vaquinha = await _vaquinhas.porId(participante.vaquinhaId);
      if (vaquinha == null) return const Falha(NaoEncontrado());
      return Sucesso((
        participante: participante,
        limites: LimitesEntrada.calcular(
          vaquinha: vaquinha,
          hoje: CalendarDate.hoje(_clock),
          participante: participante,
          pagamentos: await _pagamentos.doParticipante(id),
        ),
      ));
    });
  }
}
