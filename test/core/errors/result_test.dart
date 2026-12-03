import 'package:flutter_test/flutter_test.dart';
import 'package:vaquinha_facil/core/calendar/calendar_date.dart';
import 'package:vaquinha_facil/core/errors/failure.dart';
import 'package:vaquinha_facil/core/errors/result.dart';
import 'package:vaquinha_facil/core/ids/gerador_id.dart';

void main() {
  test('Result expõe valor ou falha', () {
    const ok = Sucesso(1);
    const erro = Falha<int>(NaoEncontrado());
    expect(ok.valorOuNulo, 1);
    expect(ok.falhaOuNula, isNull);
    expect(erro.valorOuNulo, isNull);
    expect(erro.falhaOuNula, isA<NaoEncontrado>());
  });

  test('Validacao junta erros por campo', () {
    final v = Validacao.um('fim', 'x', dataMinima: CalendarDate(2026, 1, 1));
    expect(v.codigosDe('fim'), ['x']);
    expect(v.codigosDe('titulo'), isEmpty);
    expect(
      v.erros.single,
      ErroCampo('fim', 'x', dataMinima: CalendarDate(2026, 1, 1)),
    );
    expect(v.toString(), contains('fim'));
  });

  test('falhas carregam o detalhe da regra', () {
    expect(const LimiteAtingido(20).limite, 20);
    expect(const PagamentoJaExiste('g1').pagamentoId, 'g1');
    expect(const TelefoneDuplicado('Ana').nome, 'Ana');
    final e = ErroInesperado(StateError('x'), StackTrace.empty);
    expect(e.erro, isStateError);
    expect(e.stack, StackTrace.empty);
    expect(const VaquinhaEncerrada(), isA<Failure>());
    expect(const RecorrenciaBloqueada(), isA<Failure>());
    expect(const ContatosNegado(), isA<Failure>());
  });

  test('UuidGeradorId gera ids únicos v4', () {
    const g = UuidGeradorId();
    final a = g.novo();
    expect(a, matches(RegExp(r'^[0-9a-f-]{36}$')));
    expect(g.novo(), isNot(a));
  });
}
