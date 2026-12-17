import 'package:flutter_test/flutter_test.dart';
import 'package:vaquinha_facil/core/calendar/calendar_date.dart';
import 'package:vaquinha_facil/core/errors/failure.dart';
import 'package:vaquinha_facil/features/cobranca/domain/usecases/cobrar_participante.dart';
import 'package:vaquinha_facil/features/cobranca/domain/usecases/gerar_mensagem_cobranca.dart';
import 'package:vaquinha_facil/features/pagamentos/domain/usecases/desfazer_pagamento.dart';
import 'package:vaquinha_facil/features/participantes/domain/entities/formulario_participante.dart';
import 'package:vaquinha_facil/features/participantes/domain/usecases/adicionar_participante.dart';
import 'package:vaquinha_facil/features/participantes/domain/usecases/editar_participante.dart';
import 'package:vaquinha_facil/features/participantes/domain/usecases/escolher_contato.dart';
import 'package:vaquinha_facil/features/participantes/domain/usecases/obter_participante.dart';
import 'package:vaquinha_facil/features/participantes/domain/usecases/remover_participante.dart';
import 'package:vaquinha_facil/features/participantes/domain/usecases/verificar_adicao_participante.dart';
import 'package:vaquinha_facil/features/participantes/presentation/cubit/historico_cubit.dart';
import 'package:vaquinha_facil/features/participantes/presentation/cubit/participante_form_cubit.dart';
import 'package:vaquinha_facil/features/relatorio/domain/usecases/obter_historico_participante.dart';
import 'package:vaquinha_facil/shared/estado/carga.dart';

import '../../../helpers/fakes.dart';

CalendarDate d(int a, int m, int dia) => CalendarDate(a, m, dia);

void main() {
  late BancoFalso banco;
  late CobrancaGatewayFalso gateway;
  setUp(() {
    banco = BancoFalso();
    gateway = CobrancaGatewayFalso();
  });
  tearDown(() => banco.fechar());

  ParticipanteFormCubit cubit({String? participanteId}) =>
      ParticipanteFormCubit(
        adicionar: AdicionarParticipante(
          banco.vaquinhaRepo,
          banco.participanteRepo,
          relogio(),
          IdsSequenciais(),
        ),
        editar: EditarParticipante(
          banco.participanteRepo,
          banco.vaquinhaRepo,
          banco.pagamentoRepo,
          relogio(),
        ),
        obter: ObterParticipante(
          banco.participanteRepo,
          banco.vaquinhaRepo,
          banco.pagamentoRepo,
          relogio(),
        ),
        remover: RemoverParticipante(banco.participanteRepo, relogio()),
        contatos: EscolherContato(ContatosGatewayFalso()),
        verificar: VerificarAdicaoParticipante(
          banco.vaquinhaRepo,
          banco.participanteRepo,
          relogio(),
        ),
        clock: relogio(),
        vaquinhaId: 'v1',
        participanteId: participanteId,
      );

  test('adiciona com data de entrada anterior (HU-03.4)', () async {
    banco.semear(v: [vaquinhaDeTeste(recorrencia: d(2026, 11, 2))]);
    final c = cubit();
    await c.carregar();
    expect(c.state.limites!.minima, d(2026, 11, 1));
    c
      ..nome('Maria Souza')
      ..telefone('(11) 98765-4321')
      ..entrada(d(2026, 11, 2));
    expect(c.state.alterado, isTrue);
    await c.salvar();
    expect((c.state.evento! as ParticipanteSalvo).novo, isTrue);
    expect(banco.participantes.values.single.entradaEm, d(2026, 11, 2));
    c.entrada(null);
    expect(c.state.entrada, hojeDosTestes);
    await c.close();
  });

  test('erros de campo e telefone repetido com confirmação (RF-19)', () async {
    banco.semear(
      v: [vaquinhaDeTeste()],
      p: [participanteDeTeste(id: 'p0', nome: 'Ana')],
    );
    final c = cubit();
    await c.carregar();
    await c.salvar();
    expect(c.state.erros.keys, [
      FormularioParticipante.campoNome,
      FormularioParticipante.campoTelefone,
    ]);
    c
      ..nome('Maria')
      ..telefone('11987654321');
    expect(c.state.erros, isEmpty);
    await c.salvar();
    expect((c.state.evento! as TelefoneRepetido).nome, 'Ana');
    await c.salvar(confirmarDuplicado: true);
    expect(c.state.evento, isA<ParticipanteSalvo>());
    await c.close();
  });

  test('limite atingido ou encerrada ao abrir (HU-03.3)', () async {
    banco.semear(v: [vaquinhaDeTeste(limite: 1)], p: [participanteDeTeste()]);
    final c = cubit();
    await c.carregar();
    expect(
      (c.state.evento! as FalhaParticipanteForm).failure,
      isA<LimiteAtingido>(),
    );
    await c.close();
    final x = ParticipanteFormCubit(
      adicionar: AdicionarParticipante(
        banco.vaquinhaRepo,
        banco.participanteRepo,
        relogio(),
        IdsSequenciais(),
      ),
      editar: EditarParticipante(
        banco.participanteRepo,
        banco.vaquinhaRepo,
        banco.pagamentoRepo,
        relogio(),
      ),
      obter: ObterParticipante(
        banco.participanteRepo,
        banco.vaquinhaRepo,
        banco.pagamentoRepo,
        relogio(),
      ),
      remover: RemoverParticipante(banco.participanteRepo, relogio()),
      contatos: EscolherContato(ContatosGatewayFalso()),
      verificar: VerificarAdicaoParticipante(
        banco.vaquinhaRepo,
        banco.participanteRepo,
        relogio(),
      ),
      clock: relogio(),
      vaquinhaId: 'nao-existe',
    );
    await x.carregar();
    expect(x.state.carga, Carga.naoEncontrado);
    await x.close();
  });

  test(
    'edita telefone, remove e não acha quem sumiu (HU-09, HU-11.5)',
    () async {
      banco.semear(v: [vaquinhaDeTeste()], p: [participanteDeTeste()]);
      final c = cubit(participanteId: 'p1');
      await c.carregar();
      expect(c.state.edicao, isTrue);
      expect(c.state.telefone, '(11) 98765-4321');
      c.telefone('11912345678');
      await c.salvar();
      expect((c.state.evento! as ParticipanteSalvo).novo, isFalse);
      expect(banco.participantes['p1']!.telefone.formatado, '(11) 91234-5678');
      await c.remover();
      expect((c.state.evento! as ParticipanteRemovido).nome, 'Maria Souza');
      expect(banco.participantes['p1']!.saidaEm, hojeDosTestes);
      await c.close();

      final sumiu = cubit(participanteId: 'x');
      await sumiu.carregar();
      expect(sumiu.state.carga, Carga.naoEncontrado);
      await sumiu.remover();
      expect(sumiu.state.evento, isNull);
      await sumiu.close();
    },
  );

  test('HistoricoCubit carrega e acusa quem sumiu', () async {
    banco.semear(v: [vaquinhaDeTeste()], p: [participanteDeTeste()]);
    HistoricoCubit historico(String id) => HistoricoCubit(
      ObterHistoricoParticipante(
        banco.vaquinhaRepo,
        banco.participanteRepo,
        banco.pagamentoRepo,
        relogio(),
      ),
      CobrarParticipante(
        GerarMensagemCobranca(
          banco.vaquinhaRepo,
          banco.participanteRepo,
          banco.pagamentoRepo,
          relogio(),
        ),
        gateway,
      ),
      DesfazerPagamento(banco.pagamentoRepo),
      participanteId: id,
    );
    final c = historico('p1');
    await c.carregar();
    expect(c.state.carga, Carga.pronto);
    expect(c.state.historico!.participante.id, 'p1');
    await c.close();
    final x = historico('x');
    await x.carregar();
    expect(x.state.carga, Carga.naoEncontrado);
    await x.close();
  });
}
