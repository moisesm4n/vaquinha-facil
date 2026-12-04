import 'package:equatable/equatable.dart';
import 'package:vaquinha_facil/features/pagamentos/domain/entities/pagamento.dart';
import 'package:vaquinha_facil/features/participantes/domain/entities/participante.dart';
import 'package:vaquinha_facil/features/relatorio/domain/entities/situacao_pagamento.dart';
import 'package:vaquinha_facil/features/vaquinhas/domain/entities/periodo.dart';
import 'package:vaquinha_facil/features/vaquinhas/domain/entities/vaquinha.dart';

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
  const new(this.vaquinha, this.participante, this.periodos);

  /// Vaquinha da pessoa.
  final Vaquinha vaquinha;

  /// De quem.
  final Participante participante;

  /// Períodos em que participa, do mais recente ao mais antigo.
  final List<PeriodoDoHistorico> periodos;

  @override
  List<Object?> get props => [vaquinha, participante, periodos];
}
