import 'package:flutter_test/flutter_test.dart';
import 'package:vaquinha_facil/core/calendar/calendar_date.dart';
import 'package:vaquinha_facil/core/database/app_database.dart';
import 'package:vaquinha_facil/core/errors/failure.dart';
import 'package:vaquinha_facil/core/errors/result.dart';
import 'package:vaquinha_facil/core/money/money.dart';
import 'package:vaquinha_facil/features/pagamentos/data/datasources/pagamento_dao.dart';
import 'package:vaquinha_facil/features/pagamentos/data/repositories/pagamento_repository_impl.dart';
import 'package:vaquinha_facil/features/pagamentos/domain/entities/pagamento.dart';
import 'package:vaquinha_facil/features/participantes/data/datasources/participante_dao.dart';
import 'package:vaquinha_facil/features/participantes/data/repositories/participante_repository_impl.dart';
import 'package:vaquinha_facil/features/vaquinhas/data/datasources/vaquinha_dao.dart';
import 'package:vaquinha_facil/features/vaquinhas/data/repositories/vaquinha_repository_impl.dart';
import 'package:vaquinha_facil/features/vaquinhas/domain/entities/periodo.dart';
import 'package:vaquinha_facil/features/vaquinhas/domain/entities/valor_vaquinha.dart';

import '../../../helpers/banco_memoria.dart';
import '../../../helpers/fakes.dart';

CalendarDate d(int a, int m, int dia) => CalendarDate(a, m, dia);

void main() {
  late AppDatabase db;
  late VaquinhaRepositoryImpl vaquinhas;
  late ParticipanteRepositoryImpl participantes;
  late PagamentoRepositoryImpl pagamentos;

  setUp(() async {
    db = bancoEmMemoria();
    vaquinhas = VaquinhaRepositoryImpl(VaquinhaDao(db));
    participantes = ParticipanteRepositoryImpl(ParticipanteDao(db));
    pagamentos = PagamentoRepositoryImpl(PagamentoDao(db));
  });
  tearDown(() => db.close());

  Future<void> semear() async {
    await vaquinhas.salvar(vaquinhaDeTeste(recorrencia: d(2026, 11, 2)));
    await participantes.salvar(participanteDeTeste());
    await participantes.salvar(
      participanteDeTeste(
        id: 'p2',
        nome: 'Ana',
        fone: '11912345678',
        entrada: d(2026, 11, 20),
      ),
    );
    await participantes.salvar(
      participanteDeTeste(
        id: 'p3',
        nome: 'Saiu',
        fone: '11912345679',
        saida: d(2026, 11, 8),
      ),
    );
  }

  group('VaquinhaRepositoryImpl', () {
    test('ida e volta com todos os campos', () async {
      final v =
          vaquinhaDeTeste(
            recorrencia: d(2026, 11, 2),
            finalizacao: d(2027, 1, 30),
            encerradaEm: d(2026, 12, 1),
            limite: 20,
          ).copyWith(
            valores: const [
              ValorVaquinha(
                aPartirDe: 1,
                modo: ModoValor.porPessoa,
                valor: Money(1050),
              ),
              // Histórico: o total a dividir vale da semana 6 em diante.
              ValorVaquinha(
                aPartirDe: 6,
                modo: ModoValor.total,
                valor: Money(9000),
              ),
            ],
            chavePix: () => 'pix',
            modeloMensagem: () => 'Oi {nome}',
          );
      await vaquinhas.salvar(v);
      expect(await vaquinhas.porId('v1'), v);
      expect(await vaquinhas.porId('x'), isNull);

      final semOpcionais = vaquinhaDeTeste(id: 'v2');
      await vaquinhas.salvar(semOpcionais);
      expect(await vaquinhas.porId('v2'), semOpcionais);
    });

    test('salvar de novo atualiza; streams acompanham', () async {
      final todas = vaquinhas.watchTodas().map(
        (l) => l.map((v) => v.titulo).toList(),
      );
      final uma = vaquinhas.watchPorId('v1').map((v) => v?.titulo);
      final esperadoTodas = expectLater(
        todas,
        emitsInOrder([
          <String>[],
          ['Oferta da igreja'],
          ['Rateio'],
          <String>[],
        ]),
      );
      final esperadoUma = expectLater(
        uma,
        emitsInOrder([null, 'Oferta da igreja', 'Rateio', null]),
      );
      await Future<void>.delayed(Duration.zero);
      await vaquinhas.salvar(vaquinhaDeTeste());
      await Future<void>.delayed(Duration.zero);
      await vaquinhas.salvar(vaquinhaDeTeste().copyWith(titulo: 'Rateio'));
      await Future<void>.delayed(Duration.zero);
      await vaquinhas.excluir('v1');
      await esperadoTodas;
      await esperadoUma;
    });

    test(
      'pagamentos da vaquinha: existe e maior período (RN-05, RN-19)',
      () async {
        await semear();
        expect(await vaquinhas.temPagamentos('v1'), isFalse);
        expect(await vaquinhas.maiorPeriodoPago('v1'), isNull);
        await pagamentos.inserir(pagamentoDeTeste(numero: 3));
        await pagamentos.inserir(
          pagamentoDeTeste(id: 'g2', participanteId: 'p2', numero: 4),
        );
        expect(await vaquinhas.temPagamentos('v1'), isTrue);
        expect(await vaquinhas.maiorPeriodoPago('v1'), 4);
      },
    );

    test('excluir apaga em cascata (RN-18)', () async {
      await semear();
      await pagamentos.inserir(pagamentoDeTeste());
      await vaquinhas.excluir('v1');
      expect(await participantes.porId('p1'), isNull);
      expect(await pagamentos.porId('g1'), isNull);
    });
  });

  group('ParticipanteRepositoryImpl', () {
    test('ida e volta, ativos e saída (RN-07, RN-09)', () async {
      await semear();
      expect(await participantes.porId('p1'), participanteDeTeste());
      expect(await participantes.porId('x'), isNull);
      expect(await participantes.contarAtivos('v1'), 2);
      await participantes.marcarSaida('p2', d(2026, 12, 2));
      expect((await participantes.porId('p2'))!.saidaEm, d(2026, 12, 2));
      expect(await participantes.contarAtivos('v1'), 1);
      expect(await participantes.watchDaVaquinha('v1').first, hasLength(3));
    });

    test('telefone de ativo, fora o próprio (RF-19)', () async {
      await semear();
      final fone = telefone();
      expect((await participantes.ativoComTelefone('v1', fone))?.id, 'p1');
      expect(
        await participantes.ativoComTelefone('v1', fone, excetoId: 'p1'),
        isNull,
      );
      expect(
        await participantes.ativoComTelefone('v1', telefone('11912345679')),
        isNull,
      );
      expect(await participantes.ativoComTelefone('v2', fone), isNull);
    });
  });

  group('PagamentoRepositoryImpl', () {
    test('ida e volta com valor, forma e observação', () async {
      await semear();
      final g = Pagamento(
        id: 'g1',
        participanteId: 'p1',
        numeroPeriodo: 2,
        dataPagamento: d(2026, 11, 10),
        valor: const Money(1000),
        forma: FormaPagamento.dinheiro,
        observacao: 'em mãos',
        registradoEm: DateTime.utc(2026, 11, 10, 15),
      );
      expect(await pagamentos.inserir(g), isA<Sucesso<Pagamento>>());
      expect(await pagamentos.porId('g1'), g);
      expect(await pagamentos.doPeriodo('p1', 2), g);
      expect(await pagamentos.doPeriodo('p1', 3), isNull);
    });

    test(
      'por participante: todos, quem saiu e quem não pagou (RF-38)',
      () async {
        await semear();
        await vaquinhas.salvar(vaquinhaDeTeste(id: 'v2'));
        await participantes.salvar(
          participanteDeTeste(id: 'p9', vaquinhaId: 'v2', nome: 'Outra'),
        );
        await pagamentos.inserir(pagamentoDeTeste());
        await pagamentos.inserir(pagamentoDeTeste(id: 'g2', numero: 3));
        await pagamentos.inserir(
          pagamentoDeTeste(id: 'g3', participanteId: 'p3'),
        );
        await pagamentos.inserir(
          pagamentoDeTeste(id: 'g9', participanteId: 'p9'),
        );

        final pessoas = await pagamentos.watchPorParticipante('v1').first;
        final porNome = {
          for (final p in pessoas)
            p.participante.nome: {for (final g in p.pagamentos) g.id},
        };
        expect(porNome, {
          'Maria Souza': {'g1', 'g2'},
          'Ana': <String>{},
          'Saiu': {'g3'},
        });
      },
    );

    test('segundo do mesmo período devolve o existente (RN-08)', () async {
      await semear();
      await pagamentos.inserir(pagamentoDeTeste());
      final r = await pagamentos.inserir(pagamentoDeTeste(id: 'g2'));
      expect((r.falhaOuNula! as PagamentoJaExiste).pagamentoId, 'g1');
    });

    test('erro que não é de duplicidade continua sendo erro', () async {
      await semear();
      expect(
        () =>
            pagamentos.inserir(pagamentoDeTeste(participanteId: 'nao-existe')),
        throwsA(anything),
      );
    });

    test('atualizar, listar do participante e remover', () async {
      await semear();
      await pagamentos.inserir(pagamentoDeTeste());
      await pagamentos.inserir(pagamentoDeTeste(id: 'g2', numero: 3));
      await pagamentos.atualizar(
        pagamentoDeTeste(id: 'g2', numero: 3, data: d(2026, 11, 18)),
      );
      final lista = await pagamentos.doParticipante('p1');
      expect(lista.map((g) => g.id), ['g2', 'g1']);
      expect(lista.first.dataPagamento, d(2026, 11, 18));
      await pagamentos.remover('g1');
      expect(await pagamentos.doParticipante('p1'), hasLength(1));
    });

    test('totais somam o saldo livre e listam as semanas marcadas', () async {
      await semear();
      await pagamentos.inserir(pagamentoDeTeste(numero: 2));
      await pagamentos.inserir(
        pagamentoDeTeste(id: 'g4', numero: 3, valor: const Money(500)),
      );
      await pagamentos.inserir(
        pagamentoDeTeste(id: 'g2', numero: null, valor: const Money(700)),
      );
      await pagamentos.inserir(
        pagamentoDeTeste(id: 'g3', numero: null, valor: const Money(300)),
      );
      final totais = (await pagamentos.watchTotais({'v1'}).first)['v1']!;
      final maria = totais.singleWhere((t) => t.participante.id == 'p1');
      expect(maria.livre, const Money(1000));
      expect(
        maria.marcados,
        unorderedEquals([
          (numero: 2, valor: null),
          (numero: 3, valor: const Money(500)),
        ]),
      );
      final outros = totais.where((t) => t.participante.id != 'p1');
      expect(outros.map((t) => t.livre), everyElement(Money.zero));
      expect(outros.map((t) => t.marcados), everyElement(isEmpty));
    });

    test('semana de 5 dias: quem entra no sábado participa (RN-10)', () async {
      await semear();
      await participantes.salvar(
        participanteDeTeste(
          id: 'p4',
          nome: 'Dora',
          fone: '11912345670',
          entrada: d(2026, 11, 14),
        ),
      );
      final semana2 = Periodo(
        2,
        d(2026, 11, 9),
        d(2026, 11, 13),
        fimBloco: d(2026, 11, 15),
      );
      final contagens = await pagamentos.watchContagens({'v1': semana2}).first;
      expect(contagens['v1']?.participantes, 2);
    });

    test('contagens agregadas de várias vaquinhas numa consulta', () async {
      await semear();
      await vaquinhas.salvar(vaquinhaDeTeste(id: 'v2', titulo: 'Rateio'));
      await participantes.salvar(
        participanteDeTeste(id: 'p9', vaquinhaId: 'v2', fone: '11900000000'),
      );
      await vaquinhas.salvar(vaquinhaDeTeste(id: 'v3', titulo: 'Vazia'));
      await pagamentos.inserir(pagamentoDeTeste(participanteId: 'p9'));
      final contagens = await pagamentos.watchContagens({
        'v1': Periodo(2, d(2026, 11, 9), d(2026, 11, 15)),
        'v2': Periodo(1, d(2026, 11, 1), null),
        'v3': Periodo(1, d(2026, 11, 1), null),
      }).first;
      expect(contagens['v1']?.participantes, 1);
      expect(contagens['v1']?.pagos, 0);
      expect(contagens['v1']?.ultimoPagamento, isNull);
      expect(contagens['v2']?.pagos, 1);
      expect(contagens['v2']?.ultimoPagamento, pagamentoDeTeste().registradoEm);
      expect(contagens.containsKey('v3'), isFalse);
      expect(await pagamentos.watchContagens({}).first, isEmpty);
    });

    test('contagens por vaquinha reagem a pagamentos novos', () async {
      await semear();
      final semana4 = Periodo(4, d(2026, 11, 23), d(2026, 11, 29));
      final pagos = pagamentos
          .watchContagens({'v1': semana4})
          .map((c) => (c['v1']!.participantes, c['v1']!.pagos));
      final esperado = expectLater(pagos, emitsInOrder([(2, 0), (2, 1)]));
      await Future<void>.delayed(Duration.zero);
      await pagamentos.inserir(pagamentoDeTeste(numero: 4));
      await esperado;
    });
  });
}
