/// Contato escolhido na agenda: o nome e os telefones dele.
///
/// Cada telefone diz se é celular, para a escolha do primeiro celular.
typedef ContatoDaAgenda = ({
  String nome,
  List<({String numero, bool celular})> telefones,
});

/// O Android negou o acesso aos contatos (RNF-22).
final class AcessoContatosNegado implements Exception {
  /// Cria a exceção.
  const new();
}

/// Agenda do aparelho (SDD 8, RF-15).
abstract interface class ContatosGateway {
  /// O app já pode ler os contatos, sem perguntar de novo.
  Future<bool> temAcesso();

  /// Pede a permissão e abre o seletor; `null` se a pessoa desistiu.
  ///
  /// Lança [AcessoContatosNegado] se a permissão for negada.
  Future<ContatoDaAgenda?> escolher();
}
