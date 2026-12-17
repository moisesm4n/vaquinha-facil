import 'package:flutter_test/flutter_test.dart';
import 'package:vaquinha_facil/core/calendar/calendar_date.dart';
import 'package:vaquinha_facil/core/errors/failure.dart';
import 'package:vaquinha_facil/core/errors/result.dart';
import 'package:vaquinha_facil/core/money/money.dart';
import 'package:vaquinha_facil/features/vaquinhas/domain/entities/formulario_vaquinha.dart';
import 'package:vaquinha_facil/features/vaquinhas/domain/entities/valor_vaquinha.dart';
import 'package:vaquinha_facil/features/vaquinhas/domain/usecases/criar_vaquinha.dart';
import 'package:vaquinha_facil/features/vaquinhas/domain/usecases/editar_vaquinha.dart';
import 'package:vaquinha_facil/features/vaquinhas/domain/usecases/encerrar_vaquinha.dart';
import 'package:vaquinha_facil/features/vaquinhas/domain/usecases/excluir_vaquinha.dart';
import 'package:vaquinha_facil/features/vaquinhas/domain/usecases/reabrir_vaquinha.dart';

import '../../../helpers/fakes.dart';

CalendarDate d(int a, int m, int dia) => CalendarDate(a, m, dia);

Validacao validacao(Result<Object?> r) => r.falhaOuNula! as Validacao;

void main() {
  late BancoFalso banco;
  setUp(() => banco = BancoFalso());
  tearDown(() => banco.fechar());

  group('CriarVaquinha', () {
    CriarVaquinha criar() =>
        CriarVaquinha(banco.vaquinhaRepo, relogio(), IdsSequenciais());

    test('grava com o dia de hoje e campos limpos', () async {
      final r = await criar()(
        FormularioVaquinha(
          titulo: '  Oferta da igreja ',
          dataRecorrencia: d(2026, 12, 6),
          dataFinalizacao: d(2027, 3, 1),
          limiteParticipantes: 20,
          valor: const Money(1000),
          chavePix: '  ',
        ),
      );
      final v = r.valorOuNulo!;
      expect(v.id, 'id-1');
      expect(v.titulo, 'Oferta da igreja');
      expect(v.dataCriacao, hojeDosTestes);
      expect(v.chavePix, isNull);
      expect(v.criadaEm.isUtc, isTrue);
      expect(v.valores, const [
        ValorVaquinha(
          aPartirDe: 1,
          modo: ModoValor.porPessoa,
          valor: Money(1000),
        ),
      ]);
      expect(banco.vaquinhas['id-1'], v);
    });

    test('semana de 5 dias só vale com recorrência (RN-02)', () async {
      final semanal = await criar()(
        FormularioVaquinha(
          titulo: 'Lanche',
          dataRecorrencia: d(2026, 12, 7),
          diasPorSemana: 5,
        ),
      );
      expect(semanal.valorOuNulo!.diasPorSemana, 5);
      final unica = await criar()(
        const FormularioVaquinha(titulo: 'Rifa', diasPorSemana: 5),
      );
      expect(unica.valorOuNulo!.diasPorSemana, 7);
    });

    test('semana que não é de 5 nem de 7 dias é recusada', () async {
      final r = await criar()(
        FormularioVaquinha(
          titulo: 'Lanche',
          dataRecorrencia: d(2026, 12, 7),
          diasPorSemana: 6,
        ),
      );
      expect(validacao(r).codigosDe(FormularioVaquinha.campoDias), [
        FormularioVaquinha.foraDaFaixa,
      ]);
    });

    test('chave Pix que não é de nenhum tipo é recusada (RF-07)', () async {
      final r = await criar()(
        const FormularioVaquinha(titulo: 'Oferta', chavePix: 'pix da Lúcia'),
      );
      expect(validacao(r).codigosDe(FormularioVaquinha.campoPix), [
        FormularioVaquinha.chavePixInvalida,
      ]);
      final ok = await criar()(
        const FormularioVaquinha(titulo: 'Oferta', chavePix: '529.982.247-25'),
      );
      expect(ok.valorOuNulo!.chavePix, '529.982.247-25');
    });

    test('título vazio, curto ou longo (RF-01)', () async {
      for (final (titulo, codigo) in [
        ('   ', FormularioVaquinha.vazio),
        ('Ab', FormularioVaquinha.curto),
        ('x' * 61, FormularioVaquinha.longo),
      ]) {
        final r = await criar()(FormularioVaquinha(titulo: titulo));
        expect(validacao(r).codigosDe(FormularioVaquinha.campoTitulo), [
          codigo,
        ]);
      }
      expect(banco.vaquinhas, isEmpty);
    });

    test('fim antes da recorrência, fim no passado, limite e valor', () async {
      final r = await criar()(
        FormularioVaquinha(
          titulo: 'Oferta',
          dataRecorrencia: d(2026, 12, 10),
          dataFinalizacao: d(2026, 12, 9),
          limiteParticipantes: 501,
          valor: Money.zero,
        ),
      );
      final v = validacao(r);
      expect(v.erros.map((e) => e.codigo), [
        FormularioVaquinha.fimAntesDoInicio,
        FormularioVaquinha.foraDaFaixa,
        FormularioVaquinha.naoPositivo,
      ]);
      expect(v.erros.first.dataMinima, d(2026, 12, 10));

      final passado = await criar()(
        FormularioVaquinha(titulo: 'Oferta', dataFinalizacao: d(2026, 12, 1)),
      );
      expect(
        validacao(passado).codigosDe(FormularioVaquinha.campoFinalizacao),
        [FormularioVaquinha.fimAntesDoInicio],
      );
    });

    test('recorrência no passado e fim hoje são aceitos', () async {
      final r = await criar()(
        FormularioVaquinha(
          titulo: 'Oferta',
          dataRecorrencia: d(2026, 11, 24),
          dataFinalizacao: hojeDosTestes,
          limiteParticipantes: 1,
        ),
      );
      expect(r, isA<Sucesso<Object?>>());
    });
  });

  group('EditarVaquinha', () {
    EditarVaquinha editar() =>
        EditarVaquinha(banco.vaquinhaRepo, banco.participanteRepo, relogio());

    test('vaquinha que não existe', () async {
      final r = await editar()('x', const FormularioVaquinha(titulo: 'Oferta'));
      expect(r.falhaOuNula, isA<NaoEncontrado>());
    });

    test('edita os campos e mantém criação e encerramento', () async {
      banco.semear(v: [vaquinhaDeTeste(limite: 5)]);
      final r = await editar()(
        'v1',
        const FormularioVaquinha(
          titulo: 'Rateio',
          valor: Money(500),
          chavePix: 'pix@x.com',
        ),
      );
      final v = r.valorOuNulo!;
      expect(v.titulo, 'Rateio');
      expect(v.limiteParticipantes, isNull);
      expect(v.chavePix, 'pix@x.com');
      expect(v.dataCriacao, d(2026, 11, 1));
      expect(v.valores, const [
        ValorVaquinha(
          aPartirDe: 1,
          modo: ModoValor.porPessoa,
          valor: Money(500),
        ),
      ]);
      expect(banco.vaquinhas['v1'], v);
    });

    test('cria com total a dividir (RF-06, RN-22)', () async {
      final r =
          await CriarVaquinha(banco.vaquinhaRepo, relogio(), IdsSequenciais())(
            const FormularioVaquinha(
              titulo: 'Rateio',
              valor: Money(9000),
              modoValor: ModoValor.total,
            ),
          );
      expect(r.valorOuNulo!.valores.single.modo, ModoValor.total);
    });

    group('histórico de valores (RN-20)', () {
      // Hoje (02/12) está na semana 5, de 30/11 a 06/12.
      const mil = ValorVaquinha(
        aPartirDe: 1,
        modo: ModoValor.porPessoa,
        valor: Money(1000),
      );
      FormularioVaquinha form(
        Money? valor, [
        ModoValor m = ModoValor.porPessoa,
      ]) => FormularioVaquinha(
        titulo: 'Oferta',
        dataRecorrencia: d(2026, 11, 2),
        valor: valor,
        modoValor: m,
      );
      void semear({
        List<ValorVaquinha> valores = const [mil],
        bool pagou = true,
      }) => banco.semear(
        v: [
          vaquinhaDeTeste(recorrencia: d(2026, 11, 2))
              .copyWith(valores: valores),
        ],
        p: [participanteDeTeste()],
        g: [
          if (pagou) pagamentoDeTeste(numero: null, valor: const Money(1000)),
        ],
      );

      test('sem pagamentos, o valor novo vale desde a semana 1', () async {
        semear(pagou: false);
        final v = (await editar()('v1', form(const Money(1500)))).valorOuNulo!;
        expect(v.valores, const [
          ValorVaquinha(
            aPartirDe: 1,
            modo: ModoValor.porPessoa,
            valor: Money(1500),
          ),
        ]);
      });

      test('com pagamentos, vale da próxima semana em diante', () async {
        semear();
        final v = (await editar()(
          'v1',
          form(const Money(5000), ModoValor.total),
        )).valorOuNulo!;
        expect(v.valores, const [
          mil,
          ValorVaquinha(
            aPartirDe: 6,
            modo: ModoValor.total,
            valor: Money(5000),
          ),
        ]);
        // Mudar de novo antes da semana 6 troca o valor que ainda não valeu.
        final de6 = (await editar()(
          'v1',
          form(const Money(2000)),
        )).valorOuNulo!;
        expect(de6.valores, const [
          mil,
          ValorVaquinha(
            aPartirDe: 6,
            modo: ModoValor.porPessoa,
            valor: Money(2000),
          ),
        ]);
        // O mesmo valor não mexe no histórico.
        final igual = (await editar()(
          'v1',
          form(const Money(2000)),
        )).valorOuNulo!;
        expect(igual.valores, de6.valores);
      });

      test('o primeiro valor vale para todas as semanas', () async {
        semear(valores: const []);
        final v = (await editar()('v1', form(const Money(800)))).valorOuNulo!;
        expect(v.valores.single.aPartirDe, 1);
      });

      test('a semana 1 ainda não começou: vale desde ela', () async {
        banco.semear(
          v: [
            vaquinhaDeTeste(recorrencia: d(2026, 12, 7))
                .copyWith(valores: const [mil]),
          ],
          p: [participanteDeTeste()],
          g: [pagamentoDeTeste(numero: null, valor: const Money(1000))],
        );
        final v = (await editar()(
          'v1',
          FormularioVaquinha(
            titulo: 'Oferta',
            dataRecorrencia: d(2026, 12, 7),
            valor: const Money(1200),
          ),
        )).valorOuNulo!;
        expect(v.valores.single.valor, const Money(1200));
      });

      test('tirar o valor com pagamentos é barrado', () async {
        semear();
        final r = await editar()('v1', form(null));
        final erro = validacao(r).erros.single;
        expect(erro.campo, FormularioVaquinha.campoValor);
        expect(erro.codigo, FormularioVaquinha.valorObrigatorio);
        expect(banco.vaquinhas['v1']!.valores, const [mil]);
      });

      test('sem pagamentos, dá para tirar o valor', () async {
        semear(pagou: false);
        final v = (await editar()('v1', form(null))).valorOuNulo!;
        expect(v.valores, isEmpty);
      });

      test('na última semana já começada, o valor novo é recusado', () async {
        banco.semear(
          v: [
            vaquinhaDeTeste(
              recorrencia: d(2026, 11, 2),
              finalizacao: d(2026, 12, 6),
            ).copyWith(valores: const [mil]),
          ],
          p: [participanteDeTeste()],
          g: [pagamentoDeTeste(numero: null, valor: const Money(1000))],
        );
        FormularioVaquinha comFim(CalendarDate fim) => FormularioVaquinha(
          titulo: 'Oferta',
          dataRecorrencia: d(2026, 11, 2),
          dataFinalizacao: fim,
          valor: const Money(1500),
        );
        final r = await editar()('v1', comFim(d(2026, 12, 6)));
        final erro = validacao(r).erros.single;
        expect(erro.campo, FormularioVaquinha.campoValor);
        expect(erro.codigo, FormularioVaquinha.valorSemSemana);
        expect(banco.vaquinhas['v1']!.valores, const [mil]);
        // Estendendo o fim na mesma edição, a semana 6 passa a existir.
        final v = (await editar()('v1', comFim(d(2026, 12, 13)))).valorOuNulo!;
        expect(v.valores.last.aPartirDe, 6);
      });
    });

    test('recorrência bloqueada quando há pagamentos (RN-05)', () async {
      banco.semear(
        v: [vaquinhaDeTeste(recorrencia: d(2026, 11, 2))],
        p: [participanteDeTeste()],
        g: [pagamentoDeTeste()],
      );
      final mudou = await editar()(
        'v1',
        FormularioVaquinha(titulo: 'Oferta', dataRecorrencia: d(2026, 11, 3)),
      );
      expect(mudou.falhaOuNula, isA<RecorrenciaBloqueada>());

      final igual = await editar()(
        'v1',
        FormularioVaquinha(titulo: 'Outra', dataRecorrencia: d(2026, 11, 2)),
      );
      expect(igual, isA<Sucesso<Object?>>());
    });

    test('semana de 7 para 5 dias mesmo com pagamentos', () async {
      banco.semear(
        v: [vaquinhaDeTeste(recorrencia: d(2026, 11, 2))],
        p: [participanteDeTeste()],
        g: [pagamentoDeTeste()],
      );
      final r = await editar()(
        'v1',
        FormularioVaquinha(
          titulo: 'Oferta',
          dataRecorrencia: d(2026, 11, 2),
          diasPorSemana: 5,
        ),
      );
      expect(r.valorOuNulo!.diasPorSemana, 5);
      expect(banco.vaquinhas['v1']!.diasPorSemana, 5);
    });

    test('limite abaixo dos ativos (RN-06)', () async {
      banco.semear(
        v: [vaquinhaDeTeste()],
        p: [
          participanteDeTeste(),
          participanteDeTeste(id: 'p2', fone: '11987654322'),
          participanteDeTeste(id: 'p3', saida: d(2026, 11, 20)),
        ],
      );
      final r = await editar()(
        'v1',
        const FormularioVaquinha(titulo: 'Oferta', limiteParticipantes: 1),
      );
      final erro = validacao(r).erros.single;
      expect(erro.codigo, FormularioVaquinha.limiteAbaixoDosAtivos);
      expect(erro.numero, 2);

      final ok = await editar()(
        'v1',
        const FormularioVaquinha(titulo: 'Oferta', limiteParticipantes: 2),
      );
      expect(ok, isA<Sucesso<Object?>>());
    });

    test(
      'fim antes da última semana paga, com a data mínima (RN-19)',
      () async {
        banco.semear(
          v: [vaquinhaDeTeste(recorrencia: d(2026, 11, 2))],
          p: [participanteDeTeste()],
          g: [pagamentoDeTeste(numero: 4)],
        );
        // Período 4 começa em 23/11. Fim no passado é aceito na edição.
        final antes = await editar()(
          'v1',
          FormularioVaquinha(
            titulo: 'Oferta',
            dataRecorrencia: d(2026, 11, 2),
            dataFinalizacao: d(2026, 11, 22),
          ),
        );
        final erro = validacao(antes).erros.single;
        expect(erro.codigo, FormularioVaquinha.fimAntesDeSemanaPaga);
        expect(erro.dataMinima, d(2026, 11, 23));

        final ok = await editar()(
          'v1',
          FormularioVaquinha(
            titulo: 'Oferta',
            dataRecorrencia: d(2026, 11, 2),
            dataFinalizacao: d(2026, 11, 23),
          ),
        );
        expect(ok.valorOuNulo!.dataFinalizacao, d(2026, 11, 23));
      },
    );

    test('fim no passado sem pagamentos é aceito na edição', () async {
      banco.semear(v: [vaquinhaDeTeste(finalizacao: d(2026, 11, 20))]);
      final r = await editar()(
        'v1',
        FormularioVaquinha(
          titulo: 'Outro nome',
          dataFinalizacao: d(2026, 11, 20),
        ),
      );
      expect(r, isA<Sucesso<Object?>>());
    });

    test('limite fora da faixa não consulta os ativos', () async {
      banco.semear(v: [vaquinhaDeTeste()]);
      final r = await editar()(
        'v1',
        const FormularioVaquinha(titulo: 'Oferta', limiteParticipantes: 0),
      );
      expect(validacao(r).erros.single.codigo, FormularioVaquinha.foraDaFaixa);
    });
  });

  group('EncerrarVaquinha', () {
    EncerrarVaquinha encerrar() =>
        EncerrarVaquinha(banco.vaquinhaRepo, relogio());

    test('grava hoje sem mudar a finalização (RN-13)', () async {
      banco.semear(v: [vaquinhaDeTeste(finalizacao: d(2027, 1, 30))]);
      final v = (await encerrar()('v1')).valorOuNulo!;
      expect(v.encerradaEm, hojeDosTestes);
      expect(v.dataFinalizacao, d(2027, 1, 30));
    });

    test('já encerrada ou inexistente', () async {
      banco.semear(v: [vaquinhaDeTeste(finalizacao: d(2026, 11, 30))]);
      expect((await encerrar()('v1')).falhaOuNula, isA<VaquinhaEncerrada>());
      expect((await encerrar()('x')).falhaOuNula, isA<NaoEncontrado>());
    });
  });

  group('ReabrirVaquinha', () {
    ReabrirVaquinha reabrir() => ReabrirVaquinha(banco.vaquinhaRepo, relogio());

    test('limpa o encerramento e mantém o fim futuro', () async {
      banco.semear(
        v: [
          vaquinhaDeTeste(
            finalizacao: d(2027, 1, 30),
            encerradaEm: d(2026, 11, 30),
          ),
        ],
      );
      final v = (await reabrir()('v1')).valorOuNulo!;
      expect(v.encerradaEm, isNull);
      expect(v.dataFinalizacao, d(2027, 1, 30));
    });

    test('fim já passado exige nova data ou remoção (RN-14)', () async {
      banco.semear(v: [vaquinhaDeTeste(finalizacao: d(2026, 11, 30))]);
      final sem = await reabrir()('v1');
      final erro = validacao(sem).erros.single;
      expect(erro.codigo, FormularioVaquinha.fimObrigatorioAoReabrir);
      expect(erro.dataMinima, hojeDosTestes);

      final passado = await reabrir()('v1', novoFim: TrocarFim(d(2026, 12, 1)));
      expect(
        validacao(passado).erros.single.codigo,
        FormularioVaquinha.fimNoPassado,
      );

      final nova = await reabrir()('v1', novoFim: TrocarFim(d(2027, 2, 1)));
      expect(nova.valorOuNulo!.dataFinalizacao, d(2027, 2, 1));

      banco.semear(v: [vaquinhaDeTeste(finalizacao: d(2026, 11, 30))]);
      final removida = await reabrir()('v1', novoFim: const RemoverFim());
      expect(removida.valorOuNulo!.dataFinalizacao, isNull);
    });

    test('novo fim não fica antes da última semana paga (RN-19)', () async {
      banco.semear(
        v: [
          vaquinhaDeTeste(
            recorrencia: d(2026, 11, 2),
            finalizacao: d(2026, 11, 20),
          ),
        ],
        p: [participanteDeTeste()],
        g: [pagamentoDeTeste(numero: 6)],
      );
      // Período 6 começa em 07/12, depois de hoje (pagamento antecipado).
      final r = await reabrir()('v1', novoFim: TrocarFim(d(2026, 12, 5)));
      final erro = validacao(r).erros.single;
      expect(erro.codigo, FormularioVaquinha.fimAntesDeSemanaPaga);
      expect(erro.dataMinima, d(2026, 12, 7));
    });

    test('vaquinha inexistente', () async {
      expect((await reabrir()('x')).falhaOuNula, isA<NaoEncontrado>());
    });

    test('vaquinha que não está encerrada não é reaberta', () async {
      banco.semear(v: [vaquinhaDeTeste(finalizacao: d(2027, 1, 30))]);
      final r = await reabrir()('v1', novoFim: const RemoverFim());
      expect(r.falhaOuNula, isA<VaquinhaNaoEncerrada>());
      expect(banco.vaquinhas['v1']!.dataFinalizacao, d(2027, 1, 30));
    });
  });

  group('ExcluirVaquinha', () {
    test('apaga em cascata (RN-18)', () async {
      banco.semear(
        v: [
          vaquinhaDeTeste(),
          vaquinhaDeTeste(id: 'v2'),
        ],
        p: [
          participanteDeTeste(),
          participanteDeTeste(id: 'p2', vaquinhaId: 'v2'),
        ],
        g: [
          pagamentoDeTeste(),
          pagamentoDeTeste(id: 'g2', participanteId: 'p2'),
        ],
      );
      final r = await ExcluirVaquinha(banco.vaquinhaRepo)('v1');
      expect(r, isA<Sucesso<void>>());
      expect(banco.vaquinhas.keys, ['v2']);
      expect(banco.participantes.keys, ['p2']);
      expect(banco.pagamentos.keys, ['g2']);
    });

    test('vaquinha inexistente', () async {
      final r = await ExcluirVaquinha(banco.vaquinhaRepo)('x');
      expect(r.falhaOuNula, isA<NaoEncontrado>());
    });
  });
}
