import 'package:vaquinha_facil/core/calendar/calendar_date.dart';
import 'package:vaquinha_facil/core/calendar/clock.dart';
import 'package:vaquinha_facil/core/errors/failure.dart';
import 'package:vaquinha_facil/core/errors/result.dart';
import 'package:vaquinha_facil/features/pagamentos/domain/repositories/pagamento_repository.dart';
import 'package:vaquinha_facil/features/participantes/domain/repositories/participante_repository.dart';
import 'package:vaquinha_facil/features/relatorio/domain/entities/historico_participante.dart';
import 'package:vaquinha_facil/features/relatorio/domain/entities/relatorio_periodo.dart';
import 'package:vaquinha_facil/features/vaquinhas/domain/entities/calendario_vaquinha.dart';
import 'package:vaquinha_facil/features/vaquinhas/domain/repositories/vaquinha_repository.dart';

/// Histórico de um participante, período a período (RF-27).
final class ObterHistoricoParticipante {
  /// Cria o caso de uso.
  const new(
    this._vaquinhas,
    this._participantes,
    this._pagamentos,
    this._clock,
  );

  final VaquinhaRepository _vaquinhas;
  final ParticipanteRepository _participantes;
  final PagamentoRepository _pagamentos;
  final Clock _clock;

  /// Períodos do participante [participanteId] até o atual.
  Future<Result<HistoricoParticipante>> call(String participanteId) {
    return protegido(() async {
      final participante = await _participantes.porId(participanteId);
      if (participante == null) return const Falha(NaoEncontrado());
      final vaquinha = await _vaquinhas.porId(participante.vaquinhaId);
      if (vaquinha == null) return const Falha(NaoEncontrado());

      final hoje = CalendarDate.hoje(_clock);
      final calendario = CalendarioVaquinha(vaquinha);
      final pagamentos = {
        for (final p in await _pagamentos.doParticipante(participanteId))
          p.numeroPeriodo: p,
      };
      final periodos = [
        for (var n = calendario.numeroAtual(hoje); n >= 1; n--)
          if (calendario.periodo(n) case final periodo
              when participante.participaDo(periodo))
            PeriodoDoHistorico(
              periodo,
              situacaoNoPeriodo(periodo, pagamentos[n], hoje),
              pagamentos[n],
            ),
      ];
      return Sucesso(HistoricoParticipante(vaquinha, participante, periodos));
    });
  }
}
