/// Como a folha de pagamento terminou; a tela de trás reage a isso.
sealed class ResultadoPagamento {
  const new(this.nome);

  /// Nome de quem pagou, para a snackbar.
  final String nome;
}

/// Pagamento novo gravado: a tela oferece "Desfazer" por 10 s (RF-24).
final class PagamentoRegistrado extends ResultadoPagamento {
  /// Cria o resultado.
  const new(super.nome, this.pagamentoId);

  /// Pagamento gravado.
  final String pagamentoId;
}

/// Pagamento existente alterado (RF-22).
final class PagamentoAlterado extends ResultadoPagamento {
  /// Cria o resultado.
  const new(super.nome);
}

/// Pagamento apagado pela folha, depois da confirmação (RF-24).
final class PagamentoDesfeito extends ResultadoPagamento {
  /// Cria o resultado.
  const new(super.nome);
}
