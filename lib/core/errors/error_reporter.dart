import 'package:flutter/foundation.dart';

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

/// Imprime o registro no console, só em debug; em release não envia nada.
///
/// Se o Crashlytics for adotado, outra implementação entra no `main`.
final class ConsoleErrorReporter implements ErrorReporter {
  /// Cria o reporter; os parâmetros trocam a saída e o modo nos testes.
  const new({this._imprimir = _imprimirPadrao, this._ativo = kDebugMode});

  final void Function(String texto) _imprimir;
  final bool _ativo;

  @override
  void registrar(Object erro, StackTrace? stack, {String? tela}) {
    if (_ativo) _imprimir(registroSemDadosPessoais(erro, stack, tela: tela));
  }
}

void _imprimirPadrao(String texto) => debugPrint(texto);

/// Liga um [ErrorReporter] aos erros do Flutter, da plataforma e dos
/// casos de uso; os erros chegam sem dados da pessoa.
abstract final class Erros {
  static ErrorReporter? _reporter;
  static String? Function() _telaAtual = () => null;

  /// Instala o [reporter] e os ganchos globais de erro.
  static void instalar(
    ErrorReporter reporter, {
    String? Function()? telaAtual,
  }) {
    _reporter = reporter;
    _telaAtual = telaAtual ?? () => null;
    final anterior = FlutterError.onError;
    FlutterError.onError = (detalhes) {
      registrar(detalhes.exception, detalhes.stack);
      anterior?.call(detalhes);
    };
    PlatformDispatcher.instance.onError = (erro, stack) {
      registrar(erro, stack);
      return true;
    };
  }

  /// Registra um erro que não escapou, como o de um caso de uso.
  static void registrar(Object erro, StackTrace? stack) =>
      _reporter?.registrar(erro, stack, tela: _telaAtual());

  /// Tira o reporter; usado nos testes.
  @visibleForTesting
  static void desinstalar() => _reporter = null;
}
