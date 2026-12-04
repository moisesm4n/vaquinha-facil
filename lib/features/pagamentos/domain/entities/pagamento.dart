import 'package:equatable/equatable.dart';
import 'package:vaquinha_facil/core/calendar/calendar_date.dart';
import 'package:vaquinha_facil/core/money/money.dart';

/// Como a pessoa pagou (RF-26).
enum FormaPagamento {
  /// Pix.
  pix,

  /// Dinheiro em espécie.
  dinheiro,

  /// Qualquer outra forma.
  outro,
}

/// Pagamento de um participante num período (SDD 5.1).
final class Pagamento extends Equatable {
  /// Cria o pagamento.
  const new({
    required this.id,
    required this.participanteId,
    required this.numeroPeriodo,
    required this.dataPagamento,
    required this.registradoEm,
    this.valor,
    this.forma,
    this.observacao,
  });

  /// Tamanho máximo da observação.
  static const maxObservacao = 140;

  /// Identificador (UUID).
  final String id;

  /// Quem pagou.
  final String participanteId;

  /// Período pago (AD-02).
  final int numeroPeriodo;

  /// Dia do pagamento; nunca no futuro (RN-11).
  final CalendarDate dataPagamento;

  /// Valor pago (RF-25).
  final Money? valor;

  /// Forma de pagamento (RF-26).
  final FormaPagamento? forma;

  /// Observação curta (RF-26).
  final String? observacao;

  /// Instante UTC do registro.
  final DateTime registradoEm;

  @override
  List<Object?> get props => [
    id,
    participanteId,
    numeroPeriodo,
    dataPagamento,
    valor,
    forma,
    observacao,
    registradoEm,
  ];

  @override
  bool get stringify => false;
}
