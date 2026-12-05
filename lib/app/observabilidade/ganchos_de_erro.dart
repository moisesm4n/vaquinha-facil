import 'package:flutter/foundation.dart';
import 'package:vaquinha_facil/core/errors/error_reporter.dart';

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

/// Liga o [reporter] aos erros do Flutter, da plataforma e dos casos de uso.
///
/// O handler padrão do Flutter imprime a mensagem do erro no logcat; por
/// isso ele só é chamado em [debug] (RNF-21).
void instalarGanchosDeErro(
  ErrorReporter reporter, {
  String? Function()? telaAtual,
  bool debug = kDebugMode,
}) {
  Erros.instalar(reporter, telaAtual: telaAtual);
  final anterior = FlutterError.onError;
  FlutterError.onError = (detalhes) {
    Erros.registrar(detalhes.exception, detalhes.stack);
    if (debug) anterior?.call(detalhes);
  };
  PlatformDispatcher.instance.onError = (erro, stack) {
    Erros.registrar(erro, stack);
    return true;
  };
}
