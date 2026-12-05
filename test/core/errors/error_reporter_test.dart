import 'dart:ui';

import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vaquinha_facil/core/errors/error_reporter.dart';
import 'package:vaquinha_facil/core/errors/failure.dart';
import 'package:vaquinha_facil/core/errors/result.dart';

import '../../helpers/fakes.dart';

/// Erro cuja mensagem tem dados pessoais, como um `toString` de entidade.
final class _ErroComDados implements Exception {
  @override
  String toString() => '${participanteDeTeste()} 11987654321';
}

final class _ReporterFalso implements ErrorReporter {
  final registros = <(Object, String?)>[];

  @override
  void registrar(Object erro, StackTrace? stack, {String? tela}) =>
      registros.add((erro, tela));
}

void main() {
  test('o registro tem tipo, tela e pilha, nunca a mensagem (RNF-21)', () {
    final texto = registroSemDadosPessoais(
      _ErroComDados(),
      StackTrace.fromString('#0 main'),
      tela: 'vaquinhaDetalhe',
    );
    expect(texto, contains('_ErroComDados'));
    expect(texto, contains('vaquinhaDetalhe'));
    expect(texto, contains('#0 main'));
    expect(texto, isNot(contains('Maria')));
    expect(texto, isNot(contains('98765')));
    expect(
      registroSemDadosPessoais(StateError('x'), null),
      'Erro StateError na tela desconhecida',
    );
  });

  test('console imprime só quando ativo', () {
    final saida = <String>[];
    ConsoleErrorReporter(
      imprimir: saida.add,
      ativo: false,
    ).registrar(StateError('x'), null);
    expect(saida, isEmpty);
    ConsoleErrorReporter(imprimir: saida.add)
        .registrar(_ErroComDados(), null, tela: 'inicio');
    expect(saida.single, 'Erro _ErroComDados na tela inicio');
  });

  group('Erros.instalar', () {
    late FlutterExceptionHandler? flutterAntes;
    late ErrorCallback? plataformaAntes;
    late _ReporterFalso reporter;

    setUp(() {
      flutterAntes = FlutterError.onError;
      plataformaAntes = PlatformDispatcher.instance.onError;
      reporter = _ReporterFalso();
      FlutterError.onError = (_) {};
      Erros.instalar(reporter, telaAtual: () => 'ajustes');
    });
    tearDown(() {
      FlutterError.onError = flutterAntes;
      PlatformDispatcher.instance.onError = plataformaAntes;
      Erros.desinstalar();
    });

    test('erros do Flutter e da plataforma chegam com a tela', () {
      FlutterError.onError!(FlutterErrorDetails(exception: StateError('a')));
      expect(
        PlatformDispatcher.instance.onError!(ArgumentError(), StackTrace.empty),
        isTrue,
      );
      expect(reporter.registros.map((r) => r.$2), ['ajustes', 'ajustes']);
    });

    test('erros dos casos de uso também são registrados', () async {
      final r = await protegido<int>(() => throw StateError('banco'));
      expect(r.falhaOuNula, isA<ErroInesperado>());
      final s = await Stream<Result<int>>.error(StateError('stream'))
          .protegido()
          .first;
      expect(s.falhaOuNula, isA<ErroInesperado>());
      expect(reporter.registros, hasLength(2));
    });
  });
}
