/// Situação da carga de dados de uma tela (SDD 7.2).
enum Carga {
  /// Esperando a primeira resposta.
  carregando,

  /// Dados na tela.
  pronto,

  /// Falha ao ler: a tela mostra "Não foi possível abrir seus dados".
  erro,

  /// O registro foi apagado em outra tela.
  naoEncontrado,
}
