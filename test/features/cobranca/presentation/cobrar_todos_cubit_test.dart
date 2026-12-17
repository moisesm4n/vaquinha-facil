import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:vaquinha_facil/core/calendar/calendar_date.dart';
import 'package:vaquinha_facil/core/phone/phone_number.dart';
import 'package:vaquinha_facil/features/cobranca/domain/gateways/cobranca_gateway.dart';
import 'package:vaquinha_facil/features/cobranca/domain/usecases/cobrar_participante.dart';
import 'package:vaquinha_facil/features/cobranca/domain/usecases/gerar_mensagem_cobranca.dart';
import 'package:vaquinha_facil/features/cobranca/domain/usecases/montar_fila_cobranca.dart';
import 'package:vaquinha_facil/features/cobranca/presentation/cubit/cobrar_todos_cubit.dart';
import 'package:vaquinha_facil/features/relatorio/domain/usecases/observar_relatorio_periodo.dart';
import 'package:vaquinha_facil/shared/estado/carga.dart';

import '../../../helpers/fakes.dart';

/// Gateway que falha ao abrir, como um WhatsApp que travou.
final class _GatewayQueFalha implements CobrancaGateway {
  @override
  Future<CanalCobranca> enviar(PhoneNumber telefone, String mensagem) =>
      Future.error(StateError('sem app'));
}

/// Gateway que só responde quando o teste manda.
final class _GatewayLento implements CobrancaGateway {
  final pendentes = <Completer<CanalCobranca>>[];

  @override
  Future<CanalCobranca> enviar(PhoneNumber telefone, String mensagem) {
    final c = Completer<CanalCobranca>();
    pendentes.add(c);
    return c.future;
  }
}

void main() {
  late BancoFalso banco;
  setUp(() {
    banco = BancoFalso()
      ..semear(
        v: [vaquinhaDeTeste(recorrencia: CalendarDate(2026, 11, 23))],
        p: [participanteDeTeste()],
      );
  });
  tearDown(() => banco.fechar());

  CobrarTodosCubit cubit({String vaquinhaId = 'v1', CobrancaGateway? gateway}) {
    final gerar = GerarMensagemCobranca(
      banco.vaquinhaRepo,
      banco.participanteRepo,
      banco.pagamentoRepo,
      relogio(),
    );
    return CobrarTodosCubit(
      MontarFilaCobranca(
        ObservarRelatorioPeriodo(
          banco.vaquinhaRepo,
          banco.pagamentoRepo,
          relogio(),
        ),
      ),
      gerar,
      CobrarParticipante(gerar, gateway ?? CobrancaGatewayFalso()),
      vaquinhaId: vaquinhaId,
    );
  }

  test('vaquinha que sumiu', () async {
    final c = cubit(vaquinhaId: 'x');
    await c.carregar();
    expect(c.state.carga, Carga.naoEncontrado);
    expect(await c.abrir(), isNull);
    c
      ..proximo()
      ..pular();
    expect(c.state.atual, 0);
    await c.close();
  });

  test('falha ao abrir não marca como aberta', () async {
    final c = cubit(gateway: _GatewayQueFalha());
    await c.carregar();
    expect(c.state.daVez!.participante.nome, 'Maria Souza');
    expect(c.state.seguinte, isNull);
    final r = await c.abrir();
    expect(r?.falhaOuNula, isNotNull);
    expect(c.state.daVez!.situacao, SituacaoCobranca.aguardando);
    expect(c.state.abrindo, isFalse);
    c.pular();
    expect(c.state.terminou, isTrue);
    expect(c.state.abertas, 0);
    await c.close();
  });

  test(
    'enquanto abre, a fila não anda e o resultado fica na pessoa certa',
    () async {
      banco.semear(
        p: [participanteDeTeste(id: 'p2', nome: 'Ana', fone: '11912345678')],
      );
      final lento = _GatewayLento();
      final c = cubit(gateway: lento);
      await c.carregar();
      expect(c.state.daVez!.participante.nome, 'Ana');

      final primeira = c.abrir();
      await Future<void>.delayed(Duration.zero);
      expect(c.state.abrindo, isTrue);
      lento.pendentes.single.complete(CanalCobranca.whatsapp);
      await primeira;

      // "Abrir de novo" e, logo depois, "Próximo" e "Pular": ignorados.
      final denovo = c.abrir();
      await Future<void>.delayed(Duration.zero);
      c
        ..proximo()
        ..pular();
      expect(c.state.atual, 0);
      lento.pendentes.last.complete(CanalCobranca.whatsapp);
      await denovo;

      expect(c.state.itens[0].situacao, SituacaoCobranca.aberta);
      expect(c.state.itens[1].situacao, SituacaoCobranca.aguardando);
      expect(c.state.itens[1].participante.nome, 'Maria Souza');
      c.proximo();
      expect(c.state.daVez!.participante.nome, 'Maria Souza');
      await c.close();
    },
  );
}
