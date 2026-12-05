import 'package:flutter_test/flutter_test.dart';
import 'package:vaquinha_facil/core/calendar/calendar_date.dart';
import 'package:vaquinha_facil/core/errors/failure.dart';
import 'package:vaquinha_facil/core/errors/result.dart';
import 'package:vaquinha_facil/features/cobranca/domain/entities/mensagem_cobranca.dart';
import 'package:vaquinha_facil/features/cobranca/domain/usecases/modelo_mensagem.dart';
import 'package:vaquinha_facil/features/cobranca/presentation/cubit/mensagem_cobranca_cubit.dart';
import 'package:vaquinha_facil/features/vaquinhas/domain/entities/vaquinha.dart';
import 'package:vaquinha_facil/shared/estado/carga.dart';

import '../../../helpers/fakes.dart';

/// Repositório que falha ao gravar, como um disco cheio.
final class _VaquinhasQueNaoGravam extends VaquinhaRepositoryFalso {
  new(super.banco);

  @override
  Future<void> salvar(Vaquinha vaquinha) => Future.error(StateError('cheio'));
}

void main() {
  late BancoFalso banco;
  setUp(() {
    banco = BancoFalso()
      ..semear(v: [vaquinhaDeTeste(recorrencia: CalendarDate(2026, 11, 23))]);
  });
  tearDown(() => banco.fechar());

  MensagemCobrancaCubit cubit({
    String id = 'v1',
    VaquinhaRepositoryFalso? vaquinhas,
  }) {
    final v = vaquinhas ?? banco.vaquinhaRepo;
    return MensagemCobrancaCubit(
      ObterModeloMensagem(v, banco.participanteRepo, relogio()),
      SalvarModeloMensagem(v),
      vaquinhaId: id,
    );
  }

  test('carrega o padrão e marca a mudança', () async {
    final c = cubit();
    await c.carregar();
    expect(c.state.carga, Carga.pronto);
    expect(c.state.texto, MensagemCobranca.padraoSemanal);
    expect(c.state.padrao, MensagemCobranca.padraoSemanal);
    c.texto(MensagemCobranca.padraoSemanal);
    expect(c.state.alterado, isFalse);
    c.texto('Oi {nome}');
    expect(c.state.alterado, isTrue);
    await c.close();
  });

  test('toque duplo em salvar: o segundo é ignorado', () async {
    final c = cubit();
    await c.carregar();
    c.texto('Oi {nome}');
    final primeiro = c.salvar();
    expect(await c.salvar(), isNull);
    expect(await primeiro, isA<Sucesso<void>>());
    expect(c.state.alterado, isFalse);
    expect(banco.vaquinhas['v1']!.modeloMensagem, 'Oi {nome}');
    await c.close();
  });

  test('falha ao gravar devolve a falha e mantém a mudança', () async {
    final c = cubit(vaquinhas: _VaquinhasQueNaoGravam(banco));
    await c.carregar();
    c.texto('Oi');
    final r = await c.salvar();
    expect(r?.falhaOuNula, isA<ErroInesperado>());
    expect(c.state.alterado, isTrue);
    expect(c.state.salvando, isFalse);
    await c.close();
  });

  test('vaquinha que sumiu não salva', () async {
    final c = cubit(id: 'x');
    await c.carregar();
    expect(c.state.carga, Carga.naoEncontrado);
    expect(c.state.padrao, isNull);
    expect(await c.salvar(), isNull);
    await c.close();
  });
}
