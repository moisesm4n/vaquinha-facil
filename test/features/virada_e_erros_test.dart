import 'dart:async';

import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vaquinha_facil/core/calendar/calendar_date.dart';
import 'package:vaquinha_facil/core/calendar/clock.dart';
import 'package:vaquinha_facil/core/errors/failure.dart';
import 'package:vaquinha_facil/core/errors/result.dart';
import 'package:vaquinha_facil/features/relatorio/domain/entities/relatorio_periodo.dart';
import 'package:vaquinha_facil/features/relatorio/domain/entities/situacao_pagamento.dart';
import 'package:vaquinha_facil/features/relatorio/domain/usecases/observar_relatorio_periodo.dart';
import 'package:vaquinha_facil/features/vaquinhas/domain/entities/formulario_vaquinha.dart';
import 'package:vaquinha_facil/features/vaquinhas/domain/entities/vaquinha.dart';
import 'package:vaquinha_facil/features/vaquinhas/domain/entities/vaquinha_resumo.dart';
import 'package:vaquinha_facil/features/vaquinhas/domain/usecases/criar_vaquinha.dart';
import 'package:vaquinha_facil/features/vaquinhas/domain/usecases/observar_vaquinhas.dart';

import '../helpers/fakes.dart';

CalendarDate d(int a, int m, int dia) => CalendarDate(a, m, dia);

/// Repositório cujo banco falha em tudo, como num arquivo corrompido.
final class _VaquinhaRepositoryQuebrado extends VaquinhaRepositoryFalso {
  new(super.banco);

  @override
  Future<void> salvar(Vaquinha vaquinha) async => throw StateError('disco');

  @override
  Stream<List<Vaquinha>> watchTodas() =>
      Stream.error(const FormatException('data'));

  @override
  Stream<Vaquinha?> watchPorId(String id) =>
      Stream.error(const FormatException('data'));
}

void main() {
  group('virada do dia com a tela aberta', () {
    test('relatório passa ao período novo e pendente vira atrasado', () {
      fakeAsync((async) {
        // Domingo 06/12, 23h: último dia do período 5 (30/11 a 06/12).
        final clock = FixedClock(DateTime(2026, 12, 6, 23));
        final banco = BancoFalso()
          ..semear(
            v: [vaquinhaDeTeste(recorrencia: d(2026, 11, 2))],
            p: [participanteDeTeste()],
          );
        final eventos = <RelatorioPeriodo>[];
        final sub = ObservarRelatorioPeriodo(
          banco.vaquinhaRepo,
          banco.pagamentoRepo,
          clock,
        )('v1').listen((r) => eventos.add(r.valorOuNulo!));
        async.flushMicrotasks();
        expect(eventos.last.periodo.numero, 5);
        expect(eventos.last.faltam.single.situacao, SituacaoPagamento.pendente);

        clock.instante = DateTime(2026, 12, 7, 0, 0, 1);
        async.elapse(const Duration(hours: 1));
        expect(eventos.last.periodo.numero, 6);
        expect(eventos.last.numeroAtual, 6);
        unawaited(sub.cancel());
      });
    });

    test('relatório de semana fixa: pendente vira atrasado à meia-noite', () {
      fakeAsync((async) {
        final clock = FixedClock(DateTime(2026, 12, 6, 23));
        final banco = BancoFalso()
          ..semear(
            v: [vaquinhaDeTeste(recorrencia: d(2026, 11, 2))],
            p: [participanteDeTeste()],
          );
        final situacoes = <SituacaoPagamento>[];
        final sub =
            ObservarRelatorioPeriodo(
              banco.vaquinhaRepo,
              banco.pagamentoRepo,
              clock,
            )('v1', numero: 5).listen(
              (r) => situacoes.add(r.valorOuNulo!.faltam.single.situacao),
            );
        async.flushMicrotasks();
        clock.instante = DateTime(2026, 12, 7, 0, 0, 1);
        async.elapse(const Duration(hours: 1));
        expect(situacoes, [
          SituacaoPagamento.pendente,
          SituacaoPagamento.atrasado,
        ]);
        unawaited(sub.cancel());
      });
    });

    test('Início move a vaquinha cujo fim passou para as encerradas', () {
      fakeAsync((async) {
        final clock = FixedClock(DateTime(2026, 12, 6, 23));
        final banco = BancoFalso()
          ..semear(v: [vaquinhaDeTeste(finalizacao: d(2026, 12, 6))]);
        final listas = <ListaDeVaquinhas>[];
        final sub = ObservarVaquinhas(
          banco.vaquinhaRepo,
          banco.pagamentoRepo,
          clock,
        )().listen((r) => listas.add(r.valorOuNulo!));
        async.flushMicrotasks();
        expect(listas.last.ativas, hasLength(1));

        clock.instante = DateTime(2026, 12, 7, 0, 0, 1);
        async.elapse(const Duration(hours: 1));
        expect(listas.last.ativas, isEmpty);
        expect(listas.last.encerradas, hasLength(1));
        unawaited(sub.cancel());
      });
    });
  });

  group('erros inesperados viram ErroInesperado (SDD 10.1)', () {
    late BancoFalso banco;
    setUp(() => banco = BancoFalso());
    tearDown(() => banco.fechar());

    test('caso de uso com Future', () async {
      final r = await CriarVaquinha(
        _VaquinhaRepositoryQuebrado(banco),
        relogio(),
        IdsSequenciais(),
      )(const FormularioVaquinha(titulo: 'Oferta'));
      final falha = r.falhaOuNula! as ErroInesperado;
      expect(falha.erro, isStateError);
    });

    test('casos de uso com stream', () async {
      final repo = _VaquinhaRepositoryQuebrado(banco);
      final inicio = await ObservarVaquinhas(
        repo,
        banco.pagamentoRepo,
        relogio(),
      )().first;
      expect(inicio.falhaOuNula, isA<ErroInesperado>());
      final relatorio = await ObservarRelatorioPeriodo(
        repo,
        banco.pagamentoRepo,
        relogio(),
      )('v1').first;
      expect(relatorio.falhaOuNula, isA<ErroInesperado>());
    });

    test('protegido devolve o resultado quando não há erro', () async {
      expect((await protegido(() async => const Sucesso(1))).valorOuNulo, 1);
    });
  });
}
