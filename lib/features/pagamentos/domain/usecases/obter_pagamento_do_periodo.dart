import 'dart:math';

import 'package:vaquinha_facil/core/calendar/calendar_date.dart';
import 'package:vaquinha_facil/core/calendar/clock.dart';
import 'package:vaquinha_facil/core/errors/failure.dart';
import 'package:vaquinha_facil/core/errors/result.dart';
import 'package:vaquinha_facil/core/money/money.dart';
import 'package:vaquinha_facil/core/stream/switch_map.dart';
import 'package:vaquinha_facil/features/pagamentos/domain/entities/pagamento.dart';
import 'package:vaquinha_facil/features/pagamentos/domain/entities/saldo.dart';
import 'package:vaquinha_facil/features/pagamentos/domain/repositories/pagamento_repository.dart';
import 'package:vaquinha_facil/features/participantes/domain/entities/participante.dart';
import 'package:vaquinha_facil/features/participantes/domain/repositories/participante_repository.dart';
import 'package:vaquinha_facil/features/vaquinhas/domain/entities/calendario_vaquinha.dart';
import 'package:vaquinha_facil/features/vaquinhas/domain/entities/periodo.dart';
import 'package:vaquinha_facil/features/vaquinhas/domain/entities/vaquinha.dart';
import 'package:vaquinha_facil/features/vaquinhas/domain/repositories/vaquinha_repository.dart';

/// O que a folha de pagamento mostra ao abrir (Design 5.5).
///
/// Com valor (RN-21), `periodo` é a semana tocada, se houver; `sugestao` é o
/// que falta até ela, e `atrasadas`, as semanas antes dela que o pagamento
/// quita primeiro.
typedef PagamentoDoPeriodo = ({
  Vaquinha vaquinha,
  Participante participante,
  Periodo? periodo,
  Pagamento? pagamento,
  CalendarDate hoje,
  Money? sugestao,
  List<Periodo> atrasadas,
});

/// Lê pessoa, período e o pagamento que já houver (SDD 7.1, RN-08, RN-21).
final class ObterPagamentoDoPeriodo {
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

  /// Dados da folha do participante [participanteId].
  ///
  /// Com [pagamentoId], edita aquele pagamento. Sem valor na vaquinha, o
  /// pagamento do período [numero] abre em edição (RN-08); com valor, todo
  /// pagamento novo entra no saldo.
  Future<Result<PagamentoDoPeriodo>> call(
    String participanteId, {
    int? numero,
    String? pagamentoId,
  }) {
    return protegido(() async {
      final participante = await _participantes.porId(participanteId);
      if (participante == null) return const Falha(NaoEncontrado());
      final vaquinha = await _vaquinhas.porId(participante.vaquinhaId);
      if (vaquinha == null) return const Falha(NaoEncontrado());
      final hoje = CalendarDate.hoje(_clock);
      final calendario = CalendarioVaquinha(vaquinha);

      Pagamento? pagamento;
      if (pagamentoId != null) {
        pagamento = await _pagamentos.porId(pagamentoId);
        if (pagamento == null) return const Falha(NaoEncontrado());
      } else if (!vaquinha.temValor && numero != null) {
        pagamento = await _pagamentos.doPeriodo(participanteId, numero);
      }
      final n = pagamento?.numeroPeriodo ?? numero;
      final periodo = n == null ? null : calendario.periodo(n);

      Money? sugestao;
      var atrasadas = const <Periodo>[];
      if (vaquinha.temValor && pagamento == null) {
        final saldo = await _saldo(vaquinha, participante, hoje, n);
        final falta = n == null ? saldo.emAberto : saldo.faltaAte(n);
        sugestao = falta.positivo ? falta : null;
        if (n != null) atrasadas = saldo.abertosAntesDe(n);
      }
      return Sucesso((
        vaquinha: vaquinha,
        participante: participante,
        periodo: periodo,
        pagamento: pagamento,
        hoje: hoje,
        sugestao: sugestao,
        atrasadas: atrasadas,
      ));
    });
  }

  Future<SaldoParticipante> _saldo(
    Vaquinha vaquinha,
    Participante participante,
    CalendarDate hoje,
    int? numero,
  ) async {
    final todos = await _pagamentos
        .watchPorParticipante(vaquinha.id)
        .primeiro();
    final atual = CalendarioVaquinha(vaquinha).numeroAtual(hoje);
    return SaldoParticipante.calcular(
      devidos: TabelaDevidos(vaquinha, [for (final p in todos) p.participante]),
      participante: participante,
      pagamentos: [
        for (final p in todos)
          if (p.participante.id == participante.id) ...p.pagamentos,
      ],
      hoje: hoje,
      ate: max(numero ?? atual, atual),
    );
  }
}
