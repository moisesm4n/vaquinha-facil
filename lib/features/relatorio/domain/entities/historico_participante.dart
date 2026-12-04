import 'package:equatable/equatable.dart';
import 'package:vaquinha_facil/features/pagamentos/domain/entities/pagamento.dart';
import 'package:vaquinha_facil/features/participantes/domain/entities/participante.dart';
import 'package:vaquinha_facil/features/relatorio/domain/entities/situacao_pagamento.dart';
import 'package:vaquinha_facil/features/vaquinhas/domain/entities/periodo.dart';

/// Um período no histórico do participante (RF-27).
final class PeriodoDoHistorico extends Equatable {
  /// Cria o item.
  const new(this.periodo, this.situacao, this.pagamento);

  /// Período.
  final Periodo periodo;

  /// Situação nele.
  final SituacaoPagamento situacao;

  /// Pagamento, se houver.
  final Pagamento? pagamento;

  @override
  List<Object?> get props => [periodo, situacao, pagamento];
}

/// Histórico do participante, do período mais recente ao mais antigo.
final class HistoricoParticipante extends Equatable {
  /// Cria o histórico.
  const new(this.participante, this.periodos);

  /// De quem.
  final Participante participante;

  /// Períodos em que participa, do mais recente ao mais antigo.
  final List<PeriodoDoHistorico> periodos;

  @override
  List<Object?> get props => [participante, periodos];
}
