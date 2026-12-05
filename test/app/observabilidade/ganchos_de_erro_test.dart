import 'dart:ui';

import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vaquinha_facil/app/observabilidade/ganchos_de_erro.dart';
import 'package:vaquinha_facil/core/errors/error_reporter.dart';

final class _ReporterFalso implements ErrorReporter {
  final telas = <String?>[];

  @override
  void registrar(Object erro, StackTrace? stack, {String? tela}) =>
      telas.add(tela);
}

void main() {
  test('console imprime só quando ativo', () {
    final saida = <String>[];
    ConsoleErrorReporter(
      imprimir: saida.add,
      ativo: false,
    ).registrar(StateError('x'), null);
    expect(saida, isEmpty);
    ConsoleErrorReporter(imprimir: saida.add)
        .registrar(StateError('Maria'), null, tela: 'inicio');
    expect(saida.single, 'Erro StateError na tela inicio');
  });

  group('instalarGanchosDeErro', () {
    late FlutterExceptionHandler? flutterAntes;
    late ErrorCallback? plataformaAntes;
    late _ReporterFalso reporter;
    late List<FlutterErrorDetails> padrao;

    setUp(() {
      flutterAntes = FlutterError.onError;
      plataformaAntes = PlatformDispatcher.instance.onError;
      reporter = _ReporterFalso();
      padrao = [];
      FlutterError.onError = padrao.add;
    });
    tearDown(() {
      FlutterError.onError = flutterAntes;
      PlatformDispatcher.instance.onError = plataformaAntes;
      Erros.desinstalar();
    });

    test('erros do Flutter e da plataforma chegam com a tela', () {
      instalarGanchosDeErro(reporter, telaAtual: () => 'ajustes');
      FlutterError.onError!(FlutterErrorDetails(exception: StateError('a')));
      final tratado = PlatformDispatcher.instance.onError!(
        ArgumentError(),
        StackTrace.empty,
      );
      expect(tratado, isTrue);
      expect(reporter.telas, ['ajustes', 'ajustes']);
      expect(padrao, hasLength(1));
    });

    test('em release, o handler padrão não imprime a mensagem (RNF-21)', () {
      instalarGanchosDeErro(reporter, debug: false);
      FlutterError.onError!(FlutterErrorDetails(exception: StateError('a')));
      expect(reporter.telas, [null]);
      expect(padrao, isEmpty);
    });
  });
}
