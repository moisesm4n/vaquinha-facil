import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vaquinha_facil/core/calendar/calendar_date.dart';
import 'package:vaquinha_facil/core/errors/failure.dart';
import 'package:vaquinha_facil/core/money/money.dart';
import 'package:vaquinha_facil/features/cobranca/domain/usecases/cobrar_participante.dart';
import 'package:vaquinha_facil/features/cobranca/domain/usecases/gerar_mensagem_cobranca.dart';
import 'package:vaquinha_facil/features/pagamentos/domain/usecases/desfazer_pagamento.dart';
import 'package:vaquinha_facil/features/participantes/domain/usecases/verificar_adicao_participante.dart';
import 'package:vaquinha_facil/features/relatorio/domain/usecases/compartilhar_relatorio.dart';
import 'package:vaquinha_facil/features/relatorio/domain/usecases/observar_relatorio_periodo.dart';
import 'package:vaquinha_facil/features/vaquinhas/domain/entities/formulario_vaquinha.dart';
import 'package:vaquinha_facil/features/vaquinhas/domain/usecases/criar_vaquinha.dart';
import 'package:vaquinha_facil/features/vaquinhas/domain/usecases/editar_vaquinha.dart';
import 'package:vaquinha_facil/features/vaquinhas/domain/usecases/encerrar_vaquinha.dart';
import 'package:vaquinha_facil/features/vaquinhas/domain/usecases/excluir_vaquinha.dart';
import 'package:vaquinha_facil/features/vaquinhas/domain/usecases/observar_vaquinhas.dart';
import 'package:vaquinha_facil/features/vaquinhas/domain/usecases/obter_vaquinha.dart';
import 'package:vaquinha_facil/features/vaquinhas/domain/usecases/reabrir_vaquinha.dart';
import 'package:vaquinha_facil/features/vaquinhas/presentation/cubit/inicio_cubit.dart';
import 'package:vaquinha_facil/features/vaquinhas/presentation/cubit/vaquinha_detalhe_cubit.dart';
import 'package:vaquinha_facil/features/vaquinhas/presentation/cubit/vaquinha_form_cubit.dart';
import 'package:vaquinha_facil/shared/estado/carga.dart';

import '../../../helpers/fakes.dart';

CalendarDate d(int a, int m, int dia) => CalendarDate(a, m, dia);

void main() {
  late BancoFalso banco;
  late CobrancaGatewayFalso gateway;
  late CompartilhamentoGatewayFalso compartilhado;
  setUp(() {
    banco = BancoFalso();
    gateway = CobrancaGatewayFalso();
    compartilhado = CompartilhamentoGatewayFalso();
  });
  tearDown(() => banco.fechar());

  VaquinhaFormCubit formCubit({String? id}) => VaquinhaFormCubit(
    criar: CriarVaquinha(banco.vaquinhaRepo, relogio(), IdsSequenciais()),
    editar: EditarVaquinha(banco.vaquinhaRepo, banco.participanteRepo),
    obter: ObterVaquinha(banco.vaquinhaRepo),
    encerrar: EncerrarVaquinha(banco.vaquinhaRepo, relogio()),
    reabrir: ReabrirVaquinha(banco.vaquinhaRepo, relogio()),
    excluir: ExcluirVaquinha(banco.vaquinhaRepo),
    clock: relogio(),
    vaquinhaId: id,
  );

  group('InicioCubit', () {
    blocTest<InicioCubit, InicioState>(
      'carrega as vaquinhas e alterna as encerradas',
      setUp: () => banco.semear(
        v: [
          vaquinhaDeTeste(),
          vaquinhaDeTeste(id: 'v2', encerradaEm: d(2026, 11, 1)),
        ],
      ),
      build: () => InicioCubit(
        ObservarVaquinhas(banco.vaquinhaRepo, banco.pagamentoRepo, relogio()),
      ),
      act: (c) async {
        c.iniciar();
        await Future<void>.delayed(Duration.zero);
        c.alternarEncerradas();
      },
      verify: (c) {
        expect(c.state.carga, Carga.pronto);
        expect(c.state.ativas, hasLength(1));
        expect(c.state.encerradas, hasLength(1));
        expect(c.state.mostrarEncerradas, isTrue);
        expect(c.state.vazio, isFalse);
      },
    );
  });

  group('VaquinhaDetalheCubit', () {
    VaquinhaDetalheCubit detalhe({int? numero}) => VaquinhaDetalheCubit(
      ObservarRelatorioPeriodo(
        banco.vaquinhaRepo,
        banco.pagamentoRepo,
        relogio(),
      ),
      VerificarAdicaoParticipante(
        banco.vaquinhaRepo,
        banco.participanteRepo,
        relogio(),
      ),
      ReabrirVaquinha(banco.vaquinhaRepo, relogio()),
      CobrarParticipante(
        GerarMensagemCobranca(
          banco.vaquinhaRepo,
          banco.participanteRepo,
          relogio(),
        ),
        gateway,
      ),
      DesfazerPagamento(banco.pagamentoRepo),
      CompartilharRelatorio(
        ObservarRelatorioPeriodo(
          banco.vaquinhaRepo,
          banco.pagamentoRepo,
          relogio(),
        ),
        compartilhado,
      ),
      vaquinhaId: 'v1',
      numero: numero,
    );

    blocTest<VaquinhaDetalheCubit, VaquinhaDetalheState>(
      'mostra o período pedido e navega',
      setUp: () =>
          banco.semear(v: [vaquinhaDeTeste(recorrencia: d(2026, 11, 2))]),
      build: () => detalhe(numero: 2),
      act: (c) async {
        c.iniciar();
        await Future<void>.delayed(Duration.zero);
        expect(c.state.relatorio!.periodo.numero, 2);
        c
          ..irPara(4)
          ..irPara(4);
        await Future<void>.delayed(Duration.zero);
      },
      verify: (c) {
        expect(c.state.numero, 4);
        expect(c.state.relatorio!.periodo.numero, 4);
      },
    );

    blocTest<VaquinhaDetalheCubit, VaquinhaDetalheState>(
      'vaquinha apagada vira não encontrada',
      build: detalhe,
      act: (c) async {
        c.iniciar();
        await Future<void>.delayed(Duration.zero);
      },
      verify: (c) => expect(c.state.carga, Carga.naoEncontrado),
    );

    test('verifica a adição e reabre', () async {
      banco.semear(
        v: [vaquinhaDeTeste(limite: 1, encerradaEm: d(2026, 11, 30))],
      );
      final c = detalhe();
      expect((await c.verificarAdicao()).falhaOuNula, isA<VaquinhaEncerrada>());
      expect((await c.reabrir()).valorOuNulo!.encerradaEm, isNull);
      await c.close();
    });
  });

  group('VaquinhaFormCubit', () {
    blocTest<VaquinhaFormCubit, VaquinhaFormState>(
      'cria uma vaquinha semanal com valor e limite (HU-01)',
      build: formCubit,
      act: (c) async {
        c
          ..titulo('Oferta da igreja')
          ..recorrencia(d(2026, 12, 6))
          ..limite('20')
          ..valor('10,50')
          ..chavePix('pix@igreja.org')
          ..fim(d(2027, 1, 30));
        await c.salvar();
      },
      verify: (c) {
        final evento = c.state.evento! as VaquinhaSalva;
        expect(evento.nova, isTrue);
        final v = banco.vaquinhas.values.single;
        expect(v.dataRecorrencia, d(2026, 12, 6));
        expect(v.limiteParticipantes, 20);
        expect(v.valorContribuicao, const Money(1050));
        expect(c.state.alterado, isFalse);
      },
    );

    blocTest<VaquinhaFormCubit, VaquinhaFormState>(
      '"Uma vez só" grava sem recorrência (HU-02)',
      build: formCubit,
      act: (c) async {
        c
          ..titulo('Presente')
          ..semanal(valor: false);
        await c.salvar();
      },
      verify: (_) =>
          expect(banco.vaquinhas.values.single.dataRecorrencia, isNull),
    );

    blocTest<VaquinhaFormCubit, VaquinhaFormState>(
      'erros de campo, inclusive limite e valor que não são números',
      build: formCubit,
      act: (c) async {
        c
          ..limite('vinte')
          ..valor('dez');
        await c.salvar();
        c
          ..limite('')
          ..valor('');
        await c.salvar();
      },
      verify: (c) {
        expect(
          c.state.erros[FormularioVaquinha.campoTitulo]?.codigo,
          FormularioVaquinha.vazio,
        );
        expect(banco.vaquinhas, isEmpty);
      },
    );

    test('mudar um campo limpa o erro dele', () async {
      final c = formCubit();
      await c.salvar();
      expect(c.state.erros, contains(FormularioVaquinha.campoTitulo));
      c.titulo('Oferta');
      expect(c.state.erros, isNot(contains(FormularioVaquinha.campoTitulo)));
      expect(c.state.alterado, isTrue);
      await c.close();
    });

    test('limite e valor inválidos ficam no formulário', () async {
      final c = formCubit()
        ..titulo('Oferta')
        ..limite('2x')
        ..valor('dez');
      await c.salvar();
      expect(
        c.state.erros[FormularioVaquinha.campoLimite]?.codigo,
        VaquinhaFormState.naoNumero,
      );
      expect(
        c.state.erros[FormularioVaquinha.campoValor]?.codigo,
        VaquinhaFormState.valorInvalido,
      );
      await c.close();
    });

    test('edição: carrega, trava a recorrência e salva (HU-11)', () async {
      banco.semear(
        v: [vaquinhaDeTeste(recorrencia: d(2026, 11, 2), limite: 5)],
        p: [participanteDeTeste()],
        g: [pagamentoDeTeste()],
      );
      final c = formCubit(id: 'v1');
      expect(c.state.carga, Carga.carregando);
      await c.carregar();
      expect(c.state.carga, Carga.pronto);
      expect(c.state.titulo, 'Oferta da igreja');
      expect(c.state.limite, '5');
      expect(c.state.recorrenciaBloqueada, isTrue);
      expect(c.state.edicao, isTrue);
      c
        ..semanal(valor: false)
        ..titulo('Rateio');
      expect(c.state.semanal, isTrue);
      await c.salvar();
      expect((c.state.evento! as VaquinhaSalva).nova, isFalse);
      expect(banco.vaquinhas['v1']!.titulo, 'Rateio');
      await c.close();
    });

    test('edição: limite abaixo dos ativos vira erro do campo', () async {
      banco.semear(
        v: [vaquinhaDeTeste()],
        p: [
          participanteDeTeste(),
          participanteDeTeste(id: 'p2', fone: '11912345678'),
        ],
      );
      final c = formCubit(id: 'v1');
      await c.carregar();
      c.limite('1');
      await c.salvar();
      final erro = c.state.erros[FormularioVaquinha.campoLimite]!;
      expect(erro.codigo, FormularioVaquinha.limiteAbaixoDosAtivos);
      expect(erro.numero, 2);
      await c.close();
    });

    test('edição: recorrência bloqueada no banco vira aviso', () async {
      banco.semear(v: [vaquinhaDeTeste(recorrencia: d(2026, 11, 2))]);
      final c = formCubit(id: 'v1');
      await c.carregar();
      c.recorrencia(d(2026, 11, 3));
      banco.semear(p: [participanteDeTeste()], g: [pagamentoDeTeste()]);
      await c.salvar();
      final evento = c.state.evento! as FalhaVaquinhaForm;
      expect(evento.failure, isA<RecorrenciaBloqueada>());
      expect(c.state.recorrenciaBloqueada, isTrue);
      await c.close();
    });

    test('encerrar, reabrir pedindo novo fim, reabrir e apagar', () async {
      banco.semear(v: [vaquinhaDeTeste(finalizacao: d(2026, 12, 20))]);
      final c = formCubit(id: 'v1');
      await c.carregar();
      await c.encerrar();
      expect(c.state.encerrada, isTrue);
      expect((c.state.evento! as VaquinhaEncerramentoMudou).encerrada, isTrue);
      await c.reabrir();
      expect(c.state.encerrada, isFalse);

      banco.semear(v: [vaquinhaDeTeste(finalizacao: d(2026, 11, 20))]);
      await c.reabrir();
      expect(c.state.evento, isA<ReabrirPedeNovoFim>());
      await c.reabrir(const RemoverFim());
      expect(c.state.fim, isNull);
      expect(c.state.encerrada, isFalse);
      await c.reabrir();
      expect(c.state.evento, isA<FalhaVaquinhaForm>());

      await c.apagar();
      expect(c.state.evento, isA<VaquinhaApagada>());
      expect(banco.vaquinhas, isEmpty);
      await c.apagar();
      expect(c.state.evento, isA<FalhaVaquinhaForm>());
      await c.encerrar();
      expect(c.state.evento, isA<FalhaVaquinhaForm>());
      await c.close();
    });

    test('vaquinha apagada em outra tela', () async {
      final c = formCubit(id: 'x');
      await c.carregar();
      expect(c.state.carga, Carga.naoEncontrado);
      await c.close();
    });

    test('sem id, encerrar, reabrir e apagar não fazem nada', () async {
      final c = formCubit();
      await c.carregar();
      await c.encerrar();
      await c.reabrir();
      await c.apagar();
      expect(c.state.evento, isNull);
      await c.close();
    });
  });
}
