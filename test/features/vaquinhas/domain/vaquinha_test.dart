import 'package:flutter_test/flutter_test.dart';
import 'package:vaquinha_facil/core/calendar/calendar_date.dart';
import 'package:vaquinha_facil/core/money/money.dart';
import 'package:vaquinha_facil/features/vaquinhas/domain/entities/valor_vaquinha.dart';

import '../../../helpers/fakes.dart';

void main() {
  final fim = CalendarDate(2027, 1, 30);
  final encerrou = CalendarDate(2027, 1, 20);

  test(
    'fim efetivo é o mais cedo entre finalização e encerramento (RN-13)',
    () {
      expect(vaquinhaDeTeste().fimEfetivo, isNull);
      expect(vaquinhaDeTeste(finalizacao: fim).fimEfetivo, fim);
      expect(vaquinhaDeTeste(encerradaEm: encerrou).fimEfetivo, encerrou);
      expect(
        vaquinhaDeTeste(finalizacao: fim, encerradaEm: encerrou).fimEfetivo,
        encerrou,
      );
      expect(
        vaquinhaDeTeste(finalizacao: encerrou, encerradaEm: fim).fimEfetivo,
        encerrou,
      );
    },
  );

  test('encerrada pelo encerramento manual ou pelo fim passado', () {
    expect(vaquinhaDeTeste().encerradaEmDia(fim), isFalse);
    expect(
      vaquinhaDeTeste(encerradaEm: encerrou).encerradaEmDia(encerrou),
      isTrue,
    );
    expect(vaquinhaDeTeste(finalizacao: fim).encerradaEmDia(fim), isFalse);
    expect(
      vaquinhaDeTeste(finalizacao: fim).encerradaEmDia(fim.addDays(1)),
      isTrue,
    );
  });

  test('copyWith troca e limpa campos opcionais', () {
    final v = vaquinhaDeTeste(finalizacao: fim, limite: 10);
    final c = v.copyWith(
      titulo: 'Novo',
      dataFinalizacao: () => null,
      valores: const [
        ValorVaquinha(
          aPartirDe: 1,
          modo: ModoValor.porPessoa,
          valor: Money(1000),
        ),
      ],
      chavePix: () => 'chave',
      modeloMensagem: () => 'Oi',
    );
    expect(c.titulo, 'Novo');
    expect(c.dataFinalizacao, isNull);
    expect(c.limiteParticipantes, 10);
    expect(c.valorAtual?.valor, const Money(1000));
    expect(c.chavePix, 'chave');
    expect(c.modeloMensagem, 'Oi');
    expect(v.copyWith(), v);
    expect(v.toString(), isNot(contains('Oferta')));
  });
}
