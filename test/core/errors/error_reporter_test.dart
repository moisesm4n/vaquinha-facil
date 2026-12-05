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

  test('erros dos casos de uso são registrados com a tela', () async {
    final reporter = _ReporterFalso();
    Erros.instalar(reporter, telaAtual: () => 'ajustes');
    addTearDown(Erros.desinstalar);

    final r = await protegido<int>(() => throw StateError('banco'));
    expect(r.falhaOuNula, isA<ErroInesperado>());
    final s = await Stream<Result<int>>.error(StateError('stream'))
        .protegido()
        .first;
    expect(s.falhaOuNula, isA<ErroInesperado>());
    expect(reporter.registros.map((r) => r.$2), ['ajustes', 'ajustes']);

    Erros.desinstalar();
    await protegido<int>(() => throw StateError('sem reporter'));
    expect(reporter.registros, hasLength(2));
  });
}
