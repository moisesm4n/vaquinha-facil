import 'package:flutter_test/flutter_test.dart';
import 'package:vaquinha_facil/core/calendar/calendar_date.dart';
import 'package:vaquinha_facil/features/vaquinhas/domain/entities/calendario_vaquinha.dart';
import 'package:vaquinha_facil/features/vaquinhas/domain/entities/periodo.dart';

import '../../../helpers/fakes.dart';

CalendarDate d(int a, int m, int dia) => CalendarDate(a, m, dia);

void main() {
  group('exemplo do SDD 5.2: recorrência 05/01/2027, fim 30/01/2027', () {
    final v = vaquinhaDeTeste(
      recorrencia: d(2027, 1, 5),
      finalizacao: d(2027, 1, 30),
    );
    final c = CalendarioVaquinha(v);

    test('gera 4 períodos, o último com 5 dias (RN-02, RN-03)', () {
      expect(c.ultimoNumero, 4);
      expect(c.periodo(1), Periodo(1, d(2027, 1, 5), d(2027, 1, 11)));
      expect(c.periodo(2), Periodo(2, d(2027, 1, 12), d(2027, 1, 18)));
      expect(c.periodo(3), Periodo(3, d(2027, 1, 19), d(2027, 1, 25)));
      expect(c.periodo(4), Periodo(4, d(2027, 1, 26), d(2027, 1, 30)));
    });

    test('encerrada em 20/01: último é o 3, de 19 a 20/01 (RN-13)', () {
      final e = CalendarioVaquinha(
        v.copyWith(encerradaEm: () => d(2027, 1, 20)),
      );
      expect(e.ultimoNumero, 3);
      expect(e.periodo(3), Periodo(3, d(2027, 1, 19), d(2027, 1, 20)));
      expect(e.numeroAtual(d(2027, 1, 28)), 3);
    });

    test('reabrir limpa o encerramento e devolve os períodos 3 e 4', () {
      final e = v.copyWith(encerradaEm: () => d(2027, 1, 20));
      final r = CalendarioVaquinha(e.copyWith(encerradaEm: () => null));
      expect(r.periodo(3).fim, d(2027, 1, 25));
      expect(r.periodo(4), Periodo(4, d(2027, 1, 26), d(2027, 1, 30)));
    });
  });

  group('período atual', () {
    final c = CalendarioVaquinha(vaquinhaDeTeste(recorrencia: d(2027, 1, 5)));

    test('antes da recorrência é o período 1, que começa depois (RN-04)', () {
      expect(c.numeroAtual(d(2026, 12, 2)), 1);
      expect(
        c.periodoAtual(d(2026, 12, 2)).comecaDepoisDe(d(2026, 12, 2)),
        isTrue,
      );
    });

    test('vira de semana a cada 7 dias, inclusive na virada do ano', () {
      expect(c.numeroAtual(d(2027, 1, 5)), 1);
      expect(c.numeroAtual(d(2027, 1, 11)), 1);
      expect(c.numeroAtual(d(2027, 1, 12)), 2);
      final virada = CalendarioVaquinha(
        vaquinhaDeTeste(recorrencia: d(2026, 12, 29)),
      );
      expect(virada.periodo(1).fim, d(2027, 1, 4));
      expect(virada.numeroAtual(d(2027, 1, 5)), 2);
    });

    test('sem fim, não há último período', () {
      expect(c.ultimoNumero, isNull);
      expect(c.numeroAtual(d(2027, 12, 31)), 52);
    });

    test('nunca passa do último período', () {
      final f = CalendarioVaquinha(
        vaquinhaDeTeste(
          recorrencia: d(2027, 1, 5),
          finalizacao: d(2027, 1, 30),
        ),
      );
      expect(f.numeroAtual(d(2027, 3, 1)), 4);
    });

    test('número da tela: nulo, menor que 1 ou futuro vira o atual', () {
      final hoje = d(2027, 1, 20);
      expect(c.numeroValido(null, hoje), 3);
      expect(c.numeroValido(0, hoje), 3);
      expect(c.numeroValido(9, hoje), 3);
      expect(c.numeroValido(2, hoje), 2);
    });
  });

  group('sem recorrência (RN-01)', () {
    test('período único da criação até o fim', () {
      final c = CalendarioVaquinha(
        vaquinhaDeTeste(criacao: d(2026, 11, 1), finalizacao: d(2026, 12, 24)),
      );
      expect(c.periodo(1), Periodo(1, d(2026, 11, 1), d(2026, 12, 24)));
      expect(c.numeroAtual(d(2027, 2, 1)), 1);
      expect(c.ultimoNumero, 1);
    });

    test('sem fim, o período único não termina', () {
      final c = CalendarioVaquinha(vaquinhaDeTeste());
      expect(c.periodo(1).fim, isNull);
      expect(c.periodo(1).terminouAntesDe(d(2030, 1, 1)), isFalse);
    });
  });

  group('semana de 5 dias (RN-02): recorrência na segunda 30/11/2026', () {
    final v = vaquinhaDeTeste(recorrencia: d(2026, 11, 30), dias: 5);
    final c = CalendarioVaquinha(v);

    test('cada semana tem 5 dias e a próxima começa 7 dias depois', () {
      expect(
        c.periodo(1),
        Periodo(1, d(2026, 11, 30), d(2026, 12, 4), fimBloco: d(2026, 12, 6)),
      );
      expect(c.periodo(2).inicio, d(2026, 12, 7));
      expect(c.periodo(2).fim, d(2026, 12, 11));
    });

    test('quem entra no sábado ou no domingo participa da semana (RN-10)', () {
      final semana = c.periodo(1);
      expect(
        participanteDeTeste(entrada: d(2026, 12, 6)).participaDo(semana),
        isTrue,
      );
      expect(
        participanteDeTeste(entrada: d(2026, 12, 7)).participaDo(semana),
        isFalse,
      );
    });

    test('fim no domingo encurta só o bloco (RN-03)', () {
      final f = CalendarioVaquinha(
        v.copyWith(dataFinalizacao: () => d(2026, 12, 13)),
      );
      expect(f.periodo(2).fim, d(2026, 12, 11));
      expect(f.periodo(2).fimBloco, d(2026, 12, 13));
      final s = CalendarioVaquinha(
        v.copyWith(dataFinalizacao: () => d(2026, 12, 12)),
      );
      expect(s.periodo(2).fimBloco, d(2026, 12, 12));
    });

    test('sábado e domingo ficam com a semana que acabou', () {
      expect(c.numeroNaData(d(2026, 12, 5)), 1);
      expect(c.numeroNaData(d(2026, 12, 6)), 1);
      expect(c.numeroNaData(d(2026, 12, 7)), 2);
      expect(c.periodo(1).terminouAntesDe(d(2026, 12, 5)), isTrue);
    });

    test('fim num sábado: a última semana termina na sexta (RN-03)', () {
      final f = CalendarioVaquinha(
        v.copyWith(dataFinalizacao: () => d(2026, 12, 12)),
      );
      expect(f.ultimoNumero, 2);
      expect(f.periodo(2).fim, d(2026, 12, 11));
    });

    test('fim no meio da semana a encurta (RN-03)', () {
      final f = CalendarioVaquinha(
        v.copyWith(dataFinalizacao: () => d(2026, 12, 9)),
      );
      expect(f.periodo(2), Periodo(2, d(2026, 12, 7), d(2026, 12, 9)));
      expect(f.periodo(2).fimBloco, d(2026, 12, 9));
    });

    test('começa em qualquer dia: quarta a domingo', () {
      final q = CalendarioVaquinha(
        vaquinhaDeTeste(recorrencia: d(2026, 12, 2), dias: 5),
      );
      expect(q.periodo(1).fim, d(2026, 12, 6));
      expect(q.periodo(1).fimBloco, d(2026, 12, 8));
    });

    test('trocar 7 por 5 só muda o fim, não os números', () {
      final sete = CalendarioVaquinha(v.copyWith(diasPorSemana: 7));
      for (final dia in [d(2026, 12, 1), d(2026, 12, 8), d(2026, 12, 20)]) {
        expect(c.numeroNaData(dia), sete.numeroNaData(dia));
      }
      expect(sete.periodo(2).inicio, c.periodo(2).inicio);
    });
  });

  test('encerrar antes do início não encolhe a primeira semana', () {
    final c = CalendarioVaquinha(
      vaquinhaDeTeste(recorrencia: d(2027, 1, 5), encerradaEm: d(2026, 12, 2)),
    );
    expect(c.ultimoNumero, 1);
    expect(c.periodo(1).fim, d(2027, 1, 11));
  });

  test('Periodo.contem e terminou', () {
    final p = Periodo(1, d(2027, 1, 5), d(2027, 1, 11));
    expect(p.contem(d(2027, 1, 5)), isTrue);
    expect(p.contem(d(2027, 1, 11)), isTrue);
    expect(p.contem(d(2027, 1, 12)), isFalse);
    expect(p.contem(d(2027, 1, 4)), isFalse);
    expect(p.terminouAntesDe(d(2027, 1, 11)), isFalse);
    expect(p.terminouAntesDe(d(2027, 1, 12)), isTrue);
    expect(Periodo(1, d(2027, 1, 5), null).contem(d(2030, 1, 1)), isTrue);
  });
}
