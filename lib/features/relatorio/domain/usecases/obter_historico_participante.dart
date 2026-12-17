import 'package:vaquinha_facil/core/calendar/calendar_date.dart';
import 'package:vaquinha_facil/core/calendar/clock.dart';
import 'package:vaquinha_facil/core/errors/failure.dart';
import 'package:vaquinha_facil/core/errors/result.dart';
import 'package:vaquinha_facil/core/stream/switch_map.dart';
import 'package:vaquinha_facil/features/pagamentos/domain/entities/saldo.dart';
import 'package:vaquinha_facil/features/pagamentos/domain/repositories/pagamento_repository.dart';
import 'package:vaquinha_facil/features/participantes/domain/repositories/participante_repository.dart';
import 'package:vaquinha_facil/features/relatorio/domain/entities/historico_participante.dart';
import 'package:vaquinha_facil/features/relatorio/domain/entities/relatorio_periodo.dart';
import 'package:vaquinha_facil/features/relatorio/domain/entities/situacao_pagamento.dart';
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

  /// Períodos do participante [participanteId] até 3 semanas depois do
  /// atual; com valor, também o saldo (RF-27, RN-21).
  Future<Result<HistoricoParticipante>> call(String participanteId) {
    return protegido(() async {
      final participante = await _participantes.porId(participanteId);
      if (participante == null) return const Falha(NaoEncontrado());
      final vaquinha = await _vaquinhas.porId(participante.vaquinhaId);
      if (vaquinha == null) return const Falha(NaoEncontrado());

      final hoje = CalendarDate.hoje(_clock);
      final calendario = CalendarioVaquinha(vaquinha);
      final atual = calendario.numeroAtual(hoje);
      final maximo = calendario.numeroMaximo(hoje);
      final todos = await _pagamentos
          .watchPorParticipante(vaquinha.id)
          .primeiro();
      final dele = [
        for (final p in todos)
          if (p.participante.id == participanteId) ...p.pagamentos,
      ];

      if (!vaquinha.temValor) {
        final pagamentos = {for (final g in dele) g.numeroPeriodo: g};
        final periodos = [
          for (var n = maximo; n >= 1; n--)
            if (calendario.periodo(n) case final periodo
                when participante.participaDo(periodo))
              PeriodoDoHistorico(
                periodo,
                situacaoNoPeriodo(periodo, pagamentos[n], hoje),
                pagamentos[n],
                futuro: periodo.comecaDepoisDe(hoje),
              ),
        ];
        return Sucesso(
          HistoricoParticipante(
            vaquinha,
            participante,
            periodos,
            numeroAtual: atual,
          ),
        );
      }

      final saldo = SaldoParticipante.calcular(
        devidos: TabelaDevidos(vaquinha, [
          for (final p in todos) p.participante,
        ]),
        participante: participante,
        pagamentos: dele,
        hoje: hoje,
        ate: maximo,
      );
      final periodos = [
        for (final s in saldo.semanas.reversed)
          PeriodoDoHistorico(
            s.periodo,
            s.paga
                ? SituacaoPagamento.pago
                : situacaoNoPeriodo(s.periodo, null, hoje),
            s.paga ? s.quitadaPor : null,
            falta: s.paga ? null : s.falta,
            futuro: s.periodo.comecaDepoisDe(hoje),
          ),
      ];
      return Sucesso(
        HistoricoParticipante(
          vaquinha,
          participante,
          periodos,
          numeroAtual: atual,
          saldo: (
            pago: saldo.totalPago,
            credito: saldo.credito,
            emAberto: saldo.emAberto,
          ),
        ),
      );
    });
  }
}
