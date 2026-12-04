import 'package:flutter_test/flutter_test.dart';
import 'package:vaquinha_facil/core/calendar/calendar_date.dart';
import 'package:vaquinha_facil/core/money/money.dart';
import 'package:vaquinha_facil/features/pagamentos/domain/entities/formulario_pagamento.dart';
import 'package:vaquinha_facil/features/pagamentos/domain/entities/pagamento.dart';
import 'package:vaquinha_facil/features/pagamentos/domain/entities/resultado_pagamento.dart';
import 'package:vaquinha_facil/features/pagamentos/domain/usecases/desfazer_pagamento.dart';
import 'package:vaquinha_facil/features/pagamentos/domain/usecases/editar_pagamento.dart';
import 'package:vaquinha_facil/features/pagamentos/domain/usecases/obter_pagamento_do_periodo.dart';
import 'package:vaquinha_facil/features/pagamentos/domain/usecases/registrar_pagamento.dart';
import 'package:vaquinha_facil/features/pagamentos/presentation/cubit/pagamento_sheet_cubit.dart';
import 'package:vaquinha_facil/features/vaquinhas/domain/entities/vaquinha.dart';
import 'package:vaquinha_facil/shared/estado/carga.dart';

import '../../../helpers/fakes.dart';

CalendarDate d(int a, int m, int dia) => CalendarDate(a, m, dia);

/// Falha a partir da [n]-ésima leitura, para simular erro de gravação.
final class _VaquinhasQueFalham extends VaquinhaRepositoryFalso {
  new(super.banco, this.n);

  final int n;
  var _leituras = 0;

  @override
  Future<Vaquinha?> porId(String id) {
    if (++_leituras >= n) throw StateError('disco cheio');
    return super.porId(id);
  }
}

/// Falha ao apagar, para simular erro no desfazer.
final class _PagamentosQueNaoApagam extends PagamentoRepositoryFalso {
  new(super._b);

  bool falhar = true;

  @override
  Future<void> remover(String id) {
    if (falhar) throw StateError('disco cheio');
    return super.remover(id);
  }
}

void main() {
  late BancoFalso banco;
  // Semanas a partir de 23/11/2026; hoje (02/12) está no período 2.
  setUp(() {
    banco = BancoFalso()
      ..semear(
        v: [
          vaquinhaDeTeste(
            recorrencia: d(2026, 11, 23),
            valor: const Money(1000),
          ),
        ],
        p: [participanteDeTeste()],
      );
  });
  tearDown(() => banco.fechar());

  PagamentoSheetCubit cubit({
    int numero = 2,
    VaquinhaRepositoryFalso? vaquinhas,
  }) {
    final v = vaquinhas ?? banco.vaquinhaRepo;
    return PagamentoSheetCubit(
      ObterPagamentoDoPeriodo(
        v,
        banco.participanteRepo,
        banco.pagamentoRepo,
        relogio(),
      ),
      RegistrarPagamento(
        v,
        banco.participanteRepo,
        banco.pagamentoRepo,
        relogio(),
        IdsSequenciais(),
      ),
      EditarPagamento(banco.pagamentoRepo, relogio()),
      DesfazerPagamento(banco.pagamentoRepo),
      participanteId: 'p1',
      numeroPeriodo: numero,
    );
  }

  test('abre com hoje e o valor da vaquinha (RF-21, RF-25)', () async {
    final c = cubit();
    await c.carregar();
    expect(c.state.carga, Carga.pronto);
    expect(c.state.edicao, isFalse);
    expect(c.state.data, hojeDosTestes);
    expect(c.state.valor, '10,00');
    await c.close();
  });

  test('registra e devolve o id para o "Desfazer" (HU-04.1)', () async {
    final c = cubit();
    await c.carregar();
    c
      ..forma(FormaPagamento.pix)
      ..observacao('  no envelope  ');
    final r = await c.confirmar();
    expect(r, isA<PagamentoRegistrado>());
    final g = banco.pagamentos.values.single;
    expect((r! as PagamentoRegistrado).pagamentoId, g.id);
    expect(r.nome, 'Maria Souza');
    expect(g.numeroPeriodo, 2);
    expect(g.dataPagamento, hojeDosTestes);
    expect(g.valor, const Money(1000));
    expect(g.forma, FormaPagamento.pix);
    expect(g.observacao, 'no envelope');
    await c.close();
  });

  test(
    'a data muda para trás, mas nunca para o futuro (HU-04.3, RN-11)',
    () async {
      final c = cubit();
      await c.carregar();
      c.dia(hojeDosTestes.addDays(1));
      expect(c.state.data, hojeDosTestes);
      c.dia(d(2026, 12, 1));
      await c.confirmar();
      expect(banco.pagamentos.values.single.dataPagamento, d(2026, 12, 1));
      await c.close();
    },
  );

  test('valor que não é número fica no campo e não grava', () async {
    final c = cubit();
    await c.carregar();
    c.valor('dez reais');
    expect(await c.confirmar(), isNull);
    expect(
      c.state.erroDe(FormularioPagamento.campoValor)?.codigo,
      PagamentoSheetState.valorInvalido,
    );
    c.valor('');
    expect(c.state.erros, isEmpty);
    expect(await c.confirmar(), isA<PagamentoRegistrado>());
    expect(banco.pagamentos.values.single.valor, isNull);
    await c.close();
  });

  test('erro de validação do domínio vai para o campo', () async {
    final c = cubit();
    await c.carregar();
    c
      ..valor('0')
      ..observacao('x' * 141);
    expect(await c.confirmar(), isNull);
    expect(c.state.erroDe(FormularioPagamento.campoValor), isNotNull);
    expect(c.state.erroDe(FormularioPagamento.campoObservacao), isNotNull);
    expect(c.state.salvando, isFalse);
    expect(banco.pagamentos, isEmpty);
    await c.close();
  });

  test('pagamento que chega antes vira edição (RN-08)', () async {
    final c = cubit();
    await c.carregar();
    banco.semear(g: [pagamentoDeTeste(numero: 2, data: d(2026, 11, 30))]);
    expect(await c.confirmar(), isNull);
    expect(c.state.edicao, isTrue);
    expect(c.state.data, d(2026, 11, 30));
    expect(banco.pagamentos, hasLength(1));
    await c.close();
  });

  test('edição altera a data e mantém o período (HU-04.3, RF-22)', () async {
    banco.semear(g: [pagamentoDeTeste(numero: 2, data: d(2026, 11, 30))]);
    final c = cubit();
    await c.carregar();
    expect(c.state.edicao, isTrue);
    expect(c.state.valor, '10,00');
    c.dia(d(2026, 12, 1));
    final r = await c.confirmar();
    expect(r, isA<PagamentoAlterado>());
    expect(banco.pagamentos['g1']!.dataPagamento, d(2026, 12, 1));
    expect(banco.pagamentos['g1']!.numeroPeriodo, 2);
    await c.close();
  });

  test('desfazer apaga só em edição (RF-24)', () async {
    final novo = cubit();
    await novo.carregar();
    expect(await novo.desfazer(), isNull);
    await novo.close();

    banco.semear(g: [pagamentoDeTeste(numero: 2)]);
    final c = cubit();
    await c.carregar();
    final r = await c.desfazer();
    expect(r, isA<PagamentoDesfeito>());
    expect(banco.pagamentos, isEmpty);
    await c.close();
  });

  test('semana que ainda não existe acusa erro no período', () async {
    final c = cubit(numero: 3);
    await c.carregar();
    expect(await c.confirmar(), isNull);
    expect(
      c.state.erroDe(FormularioPagamento.campoPeriodo)?.codigo,
      FormularioPagamento.periodoFuturo,
    );
    await c.close();
  });

  test('falha ao gravar mostra o aviso e mantém o que foi escolhido', () async {
    final c = cubit(vaquinhas: _VaquinhasQueFalham(banco, 2));
    await c.carregar();
    c.dia(d(2026, 12, 1));
    expect(await c.confirmar(), isNull);
    expect(c.state.erroGravacao, isTrue);
    expect(c.state.falhou, OperacaoFolha.salvar);
    expect(c.state.salvando, isFalse);
    expect(c.state.data, d(2026, 12, 1));
    await c.close();
  });

  test('falha ao desfazer guarda a operação para repetir', () async {
    banco.semear(g: [pagamentoDeTeste(numero: 2)]);
    final pagamentos = _PagamentosQueNaoApagam(banco);
    final c = PagamentoSheetCubit(
      ObterPagamentoDoPeriodo(
        banco.vaquinhaRepo,
        banco.participanteRepo,
        pagamentos,
        relogio(),
      ),
      RegistrarPagamento(
        banco.vaquinhaRepo,
        banco.participanteRepo,
        pagamentos,
        relogio(),
        IdsSequenciais(),
      ),
      EditarPagamento(pagamentos, relogio()),
      DesfazerPagamento(pagamentos),
      participanteId: 'p1',
      numeroPeriodo: 2,
    );
    await c.carregar();
    expect(await c.desfazer(), isNull);
    expect(c.state.falhou, OperacaoFolha.desfazer);
    expect(banco.pagamentos, hasLength(1));

    pagamentos.falhar = false;
    expect(await c.desfazer(), isA<PagamentoDesfeito>());
    expect(c.state.falhou, isNull);
    expect(banco.pagamentos, isEmpty);
    await c.close();
  });

  test('participante que sumiu e erro de leitura', () async {
    final sumiu = PagamentoSheetCubit(
      ObterPagamentoDoPeriodo(
        banco.vaquinhaRepo,
        banco.participanteRepo,
        banco.pagamentoRepo,
        relogio(),
      ),
      RegistrarPagamento(
        banco.vaquinhaRepo,
        banco.participanteRepo,
        banco.pagamentoRepo,
        relogio(),
        IdsSequenciais(),
      ),
      EditarPagamento(banco.pagamentoRepo, relogio()),
      DesfazerPagamento(banco.pagamentoRepo),
      participanteId: 'x',
      numeroPeriodo: 1,
    );
    await sumiu.carregar();
    expect(sumiu.state.carga, Carga.naoEncontrado);
    expect(await sumiu.confirmar(), isNull);
    await sumiu.close();

    final erro = cubit(vaquinhas: _VaquinhasQueFalham(banco, 1));
    await erro.carregar();
    expect(erro.state.carga, Carga.erro);
    await erro.close();
  });
}
