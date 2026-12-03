/// Situação de um participante num período (RN-12, SDD 5.3).
enum SituacaoPagamento {
  /// Há pagamento com o número daquele período.
  pago,

  /// Sem pagamento, e o período ainda não terminou.
  pendente,

  /// Sem pagamento, e o período já terminou.
  atrasado,
}
