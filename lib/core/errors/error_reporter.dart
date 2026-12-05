/// Destino dos erros não previstos (SDD 10.2).
abstract interface class ErrorReporter {
  /// Registra o [erro]; [tela] é a rota aberta quando ele aconteceu.
  void registrar(Object erro, StackTrace? stack, {String? tela});
}

/// Texto do registro: só o tipo do erro, a tela e a pilha (RNF-21).
///
/// Nunca usa `toString()` do erro: a mensagem pode ter nome ou telefone.
String registroSemDadosPessoais(
  Object erro,
  StackTrace? stack, {
  String? tela,
}) => [
  'Erro ${erro.runtimeType} na tela ${tela ?? 'desconhecida'}',
  if (stack != null) '$stack',
].join('\n');

/// Ponto único de registro dos erros, em Dart puro: o domain usa pelo
/// `protegido`. Os ganchos do Flutter ficam em `app/observabilidade`.
abstract final class Erros {
  static ErrorReporter? _reporter;
  static String? Function() _telaAtual = () => null;

  /// Passa a mandar os erros ao [reporter]; [telaAtual] diz a rota aberta.
  static void instalar(
    ErrorReporter reporter, {
    String? Function()? telaAtual,
  }) {
    _reporter = reporter;
    _telaAtual = telaAtual ?? () => null;
  }

  /// Registra um erro que não escapou, como o de um caso de uso.
  static void registrar(Object erro, StackTrace? stack) =>
      _reporter?.registrar(erro, stack, tela: _telaAtual());

  /// Tira o reporter; usado nos testes.
  static void desinstalar() => _reporter = null;
}
