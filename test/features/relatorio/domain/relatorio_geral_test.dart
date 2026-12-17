import 'package:flutter_test/flutter_test.dart';
import 'package:vaquinha_facil/core/calendar/calendar_date.dart';
import 'package:vaquinha_facil/core/errors/failure.dart';
import 'package:vaquinha_facil/core/errors/result.dart';
import 'package:vaquinha_facil/core/money/money.dart';
import 'package:vaquinha_facil/features/pagamentos/domain/entities/pagamento.dart';
import 'package:vaquinha_facil/features/participantes/domain/entities/participante.dart';
import 'package:vaquinha_facil/features/relatorio/domain/entities/relatorio_geral.dart';
import 'package:vaquinha_facil/features/relatorio/domain/usecases/observar_relatorio_geral.dart';
import 'package:vaquinha_facil/features/vaquinhas/domain/entities/vaquinha.dart';

import '../../../helpers/fakes.dart';

CalendarDate d(int a, int m, int dia) => CalendarDate(a, m, dia);

Pagamento pago(String quem, int numero, {Money? valor}) => Pagamento(
  id: '$quem-$numero',
  participanteId: quem,
  numeroPeriodo: numero,
  dataPagamento: d(2026, 11, 2),
  registradoEm: DateTime.utc(2026, 11, 2, 12),
  valor: valor,
);

// Semanas a partir de 02/11/2026; hoje (02/12) está no período 5.
final Vaquinha semanal = vaquinhaDeTeste(
  recorrencia: d(2026, 11, 2),
  valor: const Money(1000),
);

final Participante maria = participanteDeTeste(nome: 'Maria');
final Participante alvaro = participanteDeTeste(id: 'p2', nome: 'Álvaro');
// Entra em 20/11: deve da semana 3 (16/11 a 22/11) em diante (RN-10).
final Participante bruno = participanteDeTeste(
  id: 'p3',
  nome: 'Bruno',
  entrada: d(2026, 11, 20),
);
// Sai em 10/11: deve as semanas 1 e 2 (RN-09).
final Participante saiu = participanteDeTeste(
  id: 'p4',
  nome: 'Saiu',
  saida: d(2026, 11, 10),
);

RelatorioGeral montar(
  Vaquinha vaquinha,
  Map<Participante, List<Pagamento>> pessoas, {
  CalendarDate? hoje,
}) => RelatorioGeral.montar(
  vaquinha: vaquinha,
  hoje: hoje ?? hojeDosTestes,
  pessoas: [
    for (final MapEntry(key: p, value: g) in pessoas.entries)
      (participante: p, pagamentos: g),
  ],
);

void main() {
  group('RelatorioGeral.montar (RF-38)', () {
    final r = montar(semanal, {
      maria: [
        pago('p1', 1),
        pago('p1', 2),
        pago('p1', 3),
        pago('p1', 4, valor: const Money(1500)),
      ],
      alvaro: [for (var n = 1; n <= 6; n++) pago('p2', n)],
      bruno: [],
      saiu: [pago('p4', 1)],
    });
    LinhaRelatorioGeral de(Participante p) =>
        r.linhas.singleWhere((l) => l.participante == p);

    test('conta as semanas já começadas', () {
      expect(r.semanas, 5);
    });

    test('sem valor anotado, conta o valor por pessoa', () {
      expect(de(maria).totalPago, const Money(4500));
    });

    test('adiantado entra no total, mas não nas semanas pagas', () {
      expect(de(alvaro).totalPago, const Money(6000));
      expect(de(alvaro).semanasPagas, 5);
      expect(de(alvaro).semanasDevidas, 5);
      expect(de(alvaro).emAtraso, Money.zero);
      expect(de(alvaro).credito, const Money(1000));
    });

    test('quem entrou depois só deve da entrada em diante (RN-10)', () {
      expect(de(bruno).semanasDevidas, 3);
      expect(de(bruno).semanasPagas, 0);
      expect(de(bruno).emAtraso, const Money(3000));
    });

    test('quem saiu aparece, com o que pagou e o que ficou devendo', () {
      expect(de(saiu).semanasDevidas, 2);
      expect(de(saiu).semanasPagas, 1);
      expect(de(saiu).totalPago, const Money(1000));
      expect(de(saiu).emAtraso, const Money(1000));
    });

    test('totais somam todas as pessoas', () {
      expect(r.arrecadado, const Money(11500));
      // Os R\$ 5,00 a mais da Maria cobrem parte da semana 5 (RN-21).
      expect(r.falta, const Money(4500));
      expect(de(maria).emAtraso, const Money(500));
      expect(r.mostraValores, isTrue);
    });

    test('quem pagou mais vem primeiro', () {
      expect(r.linhas.map((l) => l.participante.nome), [
        'Álvaro',
        'Maria',
        'Saiu',
        'Bruno',
      ]);
    });
  });

  test('empate no valor: mais semanas pagas, depois o nome sem acento', () {
    final semValor = vaquinhaDeTeste(recorrencia: d(2026, 11, 2));
    final ze = participanteDeTeste(id: 'p5', nome: 'Zé');
    final r = montar(semValor, {
      ze: [pago('p5', 1)],
      maria: [],
      alvaro: [],
    });
    expect(r.linhas.map((l) => l.participante.nome), ['Zé', 'Álvaro', 'Maria']);
  });

  test('sem valor por pessoa nem anotado, não mostra valores', () {
    final r = montar(vaquinhaDeTeste(recorrencia: d(2026, 11, 2)), {
      maria: [pago('p1', 1)],
    });
    expect(r.mostraValores, isFalse);
    expect(r.falta, isNull);
    expect(r.linhas.single.emAtraso, isNull);
    expect(r.linhas.single.semanasPagas, 1);
  });

  test('sem valor por pessoa, soma só o que foi anotado', () {
    final r = montar(vaquinhaDeTeste(recorrencia: d(2026, 11, 2)), {
      maria: [pago('p1', 1, valor: const Money(2000)), pago('p1', 2)],
    });
    expect(r.mostraValores, isTrue);
    expect(r.arrecadado, const Money(2000));
    expect(r.falta, isNull);
    expect(r.linhas.single.semValorAnotado, 1);
  });

  test('sem valor por pessoa, quem pagou mais semanas vem antes', () {
    // Álvaro pagou 3 semanas sem anotar: não pode ir para o fim por ter R\$ 0.
    final r = montar(vaquinhaDeTeste(recorrencia: d(2026, 11, 2)), {
      maria: [pago('p1', 1, valor: const Money(2000))],
      alvaro: [pago('p2', 1), pago('p2', 2), pago('p2', 3)],
    });
    expect(r.linhas.map((l) => l.participante.nome), ['Álvaro', 'Maria']);
    expect(r.linhas.first.totalPago, Money.zero);
    expect(r.linhas.first.semValorAnotado, 3);
    expect(r.linhas.last.semValorAnotado, 0);
  });

  test('com valor por pessoa, nada fica sem valor anotado', () {
    final r = montar(semanal, {
      maria: [pago('p1', 1)],
    });
    expect(r.linhas.single.semValorAnotado, 0);
  });

  test('vaquinha que ainda não começou não deve nada', () {
    final futura = vaquinhaDeTeste(
      recorrencia: d(2026, 12, 7),
      valor: const Money(1000),
    );
    final r = montar(futura, {maria: []});
    expect(r.semanas, 0);
    expect(r.linhas.single.semanasDevidas, 0);
    expect(r.falta, Money.zero);
  });

  test('período único conta como um período', () {
    final r = montar(vaquinhaDeTeste(valor: const Money(5000)), {
      maria: [pago('p1', 1)],
      alvaro: [],
    });
    expect(r.semanas, 1);
    expect(r.arrecadado, const Money(5000));
    expect(r.falta, const Money(5000));
  });

  test('período único: quem entrou depois do fim não deve nada', () {
    final curta = vaquinhaDeTeste(
      valor: const Money(5000),
      finalizacao: d(2026, 11, 30),
    );
    final depois = participanteDeTeste(
      id: 'p6',
      nome: 'Depois',
      entrada: d(2026, 12, 1),
    );
    final r = montar(curta, {depois: []});
    expect(r.linhas.single.semanasDevidas, 0);
    expect(r.linhas.single.emAtraso, Money.zero);
  });

  group('ObservarRelatorioGeral', () {
    late BancoFalso banco;
    setUp(() {
      banco = BancoFalso()
        ..semear(v: [semanal], p: [maria, alvaro], g: [pago('p1', 1)]);
    });
    tearDown(() => banco.fechar());

    ObservarRelatorioGeral observar() => ObservarRelatorioGeral(
      banco.vaquinhaRepo,
      banco.pagamentoRepo,
      relogio(),
    );

    test('monta a partir do banco e refaz quando alguém paga', () async {
      final totais = observar()('v1').map((r) => r.valorOuNulo!.arrecadado);
      final esperado = expectLater(
        totais,
        emitsInOrder([const Money(1000), const Money(2000)]),
      );
      await Future<void>.delayed(Duration.zero);
      await banco.pagamentoRepo.inserir(pago('p2', 1));
      await esperado;
    });

    test('vaquinha que não existe dá NaoEncontrado', () async {
      final r = await observar()('nenhuma').first;
      expect(r, isA<Falha<RelatorioGeral>>());
      expect((r as Falha).failure, isA<NaoEncontrado>());
    });
  });
}
