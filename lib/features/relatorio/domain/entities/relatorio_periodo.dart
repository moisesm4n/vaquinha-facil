import 'package:equatable/equatable.dart';
import 'package:vaquinha_facil/core/calendar/calendar_date.dart';
import 'package:vaquinha_facil/core/money/money.dart';
import 'package:vaquinha_facil/core/text/ordenacao.dart';
import 'package:vaquinha_facil/features/pagamentos/domain/entities/pagamento.dart';
import 'package:vaquinha_facil/features/pagamentos/domain/repositories/pagamento_repository.dart';
import 'package:vaquinha_facil/features/participantes/domain/entities/participante.dart';
import 'package:vaquinha_facil/features/relatorio/domain/entities/situacao_pagamento.dart';
import 'package:vaquinha_facil/features/vaquinhas/domain/entities/periodo.dart';
import 'package:vaquinha_facil/features/vaquinhas/domain/entities/vaquinha.dart';

/// Situação de quem tem ou não [pagamento] no [periodo] em [hoje] (RN-12).
SituacaoPagamento situacaoNoPeriodo(
  Periodo periodo,
  Pagamento? pagamento,
  CalendarDate hoje,
) {
  if (pagamento != null) return SituacaoPagamento.pago;
  if (periodo.terminouAntesDe(hoje)) return SituacaoPagamento.atrasado;
  return SituacaoPagamento.pendente;
}

/// Uma pessoa no relatório do período.
final class LinhaRelatorio extends Equatable {
  /// Cria a linha.
  const new(this.participante, this.pagamento, this.situacao);

  /// Quem.
  final Participante participante;

  /// Pagamento do período, se houver.
  final Pagamento? pagamento;

  /// Pago, pendente ou atrasado.
  final SituacaoPagamento situacao;

  @override
  List<Object?> get props => [participante, pagamento, situacao];
}

/// Resumo do período (RF-30, SDD 5.3).
final class ResumoPeriodo extends Equatable {
  /// Cria o resumo.
  const new({
    required this.pagos,
    required this.faltam,
    this.arrecadado,
    this.pendente,
  });

  /// Quantos pagaram.
  final int pagos;

  /// Quantos faltam.
  final int faltam;

  /// Soma dos valores conhecidos; nulo quando é zero.
  final Money? arrecadado;

  /// Quanto falta; só existe com valor por pessoa na vaquinha.
  final Money? pendente;

  /// Total de pessoas no período.
  int get total => pagos + faltam;

  @override
  List<Object?> get props => [pagos, faltam, arrecadado, pendente];
}

/// Relatório de um período: quem falta, quem pagou e o resumo (RF-28 a RF-30).
final class RelatorioPeriodo extends Equatable {
  /// Cria o relatório.
  const new({
    required this.vaquinha,
    required this.periodo,
    required this.numeroAtual,
    required this.encerrada,
    required this.faltam,
    required this.pagaram,
    required this.resumo,
    this.comecaDepois = false,
  });

  /// Monta o relatório das [linhas] do período, já filtradas pelo banco.
  ///
  /// Refaz o filtro de participação e ordena os nomes sem acentos (SDD 6.1).
  factory montar({
    required Vaquinha vaquinha,
    required Periodo periodo,
    required int numeroAtual,
    required CalendarDate hoje,
    required List<LinhaDoPeriodo> linhas,
  }) {
    final todas = [
      for (final l in linhas)
        if (l.participante.participaDo(periodo))
          LinhaRelatorio(
            l.participante,
            l.pagamento,
            situacaoNoPeriodo(periodo, l.pagamento, hoje),
          ),
    ]..sort((a, b) => compararNomes(a.participante.nome, b.participante.nome));
    final pagaram = todas.where((l) => l.pagamento != null).toList();
    final faltam = todas.where((l) => l.pagamento == null).toList();

    final valorPorPessoa = vaquinha.valorContribuicao;
    var arrecadado = Money.zero;
    for (final l in pagaram) {
      arrecadado += l.pagamento!.valor ?? valorPorPessoa ?? Money.zero;
    }
    return RelatorioPeriodo(
      vaquinha: vaquinha,
      periodo: periodo,
      numeroAtual: numeroAtual,
      encerrada: vaquinha.encerradaEmDia(hoje),
      comecaDepois: periodo.comecaDepoisDe(hoje),
      faltam: faltam,
      pagaram: pagaram,
      resumo: ResumoPeriodo(
        pagos: pagaram.length,
        faltam: faltam.length,
        arrecadado: arrecadado.positivo ? arrecadado : null,
        pendente: valorPorPessoa == null
            ? null
            : valorPorPessoa * faltam.length,
      ),
    );
  }

  /// Vaquinha do relatório.
  final Vaquinha vaquinha;

  /// Quem falta e pode ser cobrado: semana já começou e a pessoa não saiu.
  ///
  /// Regra única do "Cobrar" da linha e do "Cobrar todos" (RF-32, RF-33).
  List<LinhaRelatorio> get cobraveis => comecaDepois
      ? const []
      : [
          for (final l in faltam)
            if (l.participante.saidaEm == null) l,
        ];

  /// Período exibido.
  final Periodo periodo;

  /// Número do período atual, limite da navegação (RF-29).
  final int numeroAtual;

  /// Vaquinha encerrada (RN-13).
  final bool encerrada;

  /// "Falta pagar", em ordem alfabética.
  final List<LinhaRelatorio> faltam;

  /// "Já pagaram", em ordem alfabética.
  final List<LinhaRelatorio> pagaram;

  /// Totais do período.
  final ResumoPeriodo resumo;

  /// O período ainda não começou: "Começa em dd/mm" (RN-04).
  final bool comecaDepois;

  /// Dá para ir ao período anterior.
  bool get podeVoltar => periodo.numero > 1;

  /// Dá para ir ao próximo período, sem passar do atual (RF-29).
  bool get podeAvancar => periodo.numero < numeroAtual;

  @override
  List<Object?> get props => [
    vaquinha,
    periodo,
    numeroAtual,
    encerrada,
    faltam,
    pagaram,
    resumo,
    comecaDepois,
  ];
}
