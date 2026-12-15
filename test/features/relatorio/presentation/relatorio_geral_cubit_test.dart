import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:vaquinha_facil/core/calendar/calendar_date.dart';
import 'package:vaquinha_facil/core/money/money.dart';
import 'package:vaquinha_facil/features/pagamentos/domain/entities/pagamento.dart';
import 'package:vaquinha_facil/features/pagamentos/domain/repositories/pagamento_repository.dart';
import 'package:vaquinha_facil/features/relatorio/domain/usecases/observar_relatorio_geral.dart';
import 'package:vaquinha_facil/features/relatorio/presentation/cubit/relatorio_geral_cubit.dart';
import 'package:vaquinha_facil/shared/estado/carga.dart';

import '../../../helpers/fakes.dart';

/// Leitura que quebra quando [falhar] está ligado, como um banco corrompido.
final class _PagamentosQueFalham extends PagamentoRepositoryFalso {
  new(super._b);

  bool falhar = false;

  /// Assinaturas da consulta ainda abertas.
  int ativas = 0;

  @override
  Stream<List<ParticipanteComPagamentos>> watchPorParticipante(
    String vaquinhaId,
  ) {
    StreamSubscription<List<ParticipanteComPagamentos>>? fonte;
    late final StreamController<List<ParticipanteComPagamentos>> saida;
    saida = StreamController(
      onListen: () {
        ativas++;
        fonte = super.watchPorParticipante(vaquinhaId).listen((pessoas) {
          falhar
              ? saida.addError(StateError('disco ilegível'))
              : saida.add(pessoas);
        });
      },
      onCancel: () {
        ativas--;
        return fonte?.cancel();
      },
    );
    return saida.stream;
  }
}

Pagamento pago(String quem, int numero) => Pagamento(
  id: '$quem-$numero',
  participanteId: quem,
  numeroPeriodo: numero,
  dataPagamento: CalendarDate(2026, 11, 2),
  registradoEm: DateTime.utc(2026, 11, 2, 12),
);

void main() {
  late BancoFalso banco;
  late _PagamentosQueFalham pagamentos;
  setUp(() {
    banco = BancoFalso()
      ..semear(
        v: [
          vaquinhaDeTeste(
            recorrencia: CalendarDate(2026, 11, 2),
            valor: const Money(1000),
          ),
        ],
        p: [participanteDeTeste(nome: 'Maria')],
        g: [pago('p1', 1)],
      );
    pagamentos = _PagamentosQueFalham(banco);
  });
  tearDown(() => banco.fechar());

  RelatorioGeralCubit cubit({String vaquinhaId = 'v1'}) => RelatorioGeralCubit(
    ObservarRelatorioGeral(banco.vaquinhaRepo, pagamentos, relogio()),
    vaquinhaId: vaquinhaId,
  );

  test('começa carregando e mostra o relatório', () async {
    final c = cubit();
    expect(c.state.carga, Carga.carregando);
    c.iniciar();
    await Future<void>.delayed(Duration.zero);
    expect(c.state.carga, Carga.pronto);
    expect(c.state.relatorio!.arrecadado, const Money(1000));
    await c.close();
  });

  test('vaquinha inexistente vira não encontrada', () async {
    final c = cubit(vaquinhaId: 'nenhuma')..iniciar();
    await Future<void>.delayed(Duration.zero);
    expect(c.state.carga, Carga.naoEncontrado);
    expect(c.state.relatorio, isNull);
    await c.close();
  });

  test('erro com relatório na tela mantém os dados', () async {
    final c = cubit()..iniciar();
    await Future<void>.delayed(Duration.zero);
    final antes = c.state.relatorio;
    pagamentos.falhar = true;
    banco.avisar();
    await Future<void>.delayed(Duration.zero);
    expect(c.state.carga, Carga.erro);
    expect(c.state.relatorio, same(antes));
    await c.close();
  });

  test('tentar de novo troca a assinatura e volta a mostrar', () async {
    pagamentos.falhar = true;
    final c = cubit()..iniciar();
    await Future<void>.delayed(Duration.zero);
    expect(c.state.carga, Carga.erro);
    expect(c.state.relatorio, isNull);

    pagamentos.falhar = false;
    c.iniciar();
    await Future<void>.delayed(Duration.zero);
    expect(c.state.carga, Carga.pronto);
    // A assinatura antiga foi cancelada: só a nova segue aberta.
    expect(pagamentos.ativas, 1);

    await banco.pagamentoRepo.inserir(pago('p1', 2));
    await Future<void>.delayed(Duration.zero);
    expect(c.state.relatorio!.arrecadado, const Money(2000));
    expect(pagamentos.ativas, 1);
    await c.close();
    expect(pagamentos.ativas, 0);
  });
}
