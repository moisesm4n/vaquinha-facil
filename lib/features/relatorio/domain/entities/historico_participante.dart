import 'package:equatable/equatable.dart';
import 'package:vaquinha_facil/core/money/money.dart';
import 'package:vaquinha_facil/features/pagamentos/domain/entities/pagamento.dart';
import 'package:vaquinha_facil/features/participantes/domain/entities/participante.dart';
import 'package:vaquinha_facil/features/relatorio/domain/entities/situacao_pagamento.dart';
import 'package:vaquinha_facil/features/vaquinhas/domain/entities/periodo.dart';
import 'package:vaquinha_facil/features/vaquinhas/domain/entities/vaquinha.dart';

/// Um período no histórico do participante (RF-27).
final class PeriodoDoHistorico extends Equatable {
  /// Cria o item.
  const new(
    this.periodo,
    this.situacao,
    this.pagamento, {
    this.falta,
    this.futuro = false,
  });

  /// Período.
  final Periodo periodo;

  /// Situação nele; a semana futura sem pagamento fica pendente.
  final SituacaoPagamento situacao;

  /// Pagamento, se houver; com valor, o que completou a semana (RN-21).
  final Pagamento? pagamento;

  /// Com valor, quanto falta na semana; nulo se está paga.
  final Money? falta;

  /// A semana ainda não começou: uma das 3 seguintes (RF-27).
  final bool futuro;

  @override
  List<Object?> get props => [periodo, situacao, pagamento, falta, futuro];
}

/// Pago, crédito e em aberto de quem está numa vaquinha com valor (RN-21).
typedef ResumoSaldo = ({Money pago, Money credito, Money emAberto});

/// Histórico do participante, do período mais recente ao mais antigo.
final class HistoricoParticipante extends Equatable {
  /// Cria o histórico.
  const new(
    this.vaquinha,
    this.participante,
    this.periodos, {
    this.numeroAtual = 1,
    this.saldo,
  });

  /// Vaquinha da pessoa.
  final Vaquinha vaquinha;

  /// De quem.
  final Participante participante;

  /// Períodos em que participa, do mais recente ao mais antigo; começa até
  /// 3 semanas depois da atual (RF-27).
  final List<PeriodoDoHistorico> periodos;

  /// Número do período atual.
  final int numeroAtual;

  /// Saldo da pessoa; só com valor na vaquinha (RN-21).
  final ResumoSaldo? saldo;

  /// O período atual, se a pessoa participa dele.
  PeriodoDoHistorico? get atual =>
      periodos.where((p) => p.periodo.numero == numeroAtual).firstOrNull;

  @override
  List<Object?> get props => [
    vaquinha,
    participante,
    periodos,
    numeroAtual,
    saldo,
  ];
}
