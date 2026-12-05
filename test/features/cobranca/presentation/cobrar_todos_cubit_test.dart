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
}
