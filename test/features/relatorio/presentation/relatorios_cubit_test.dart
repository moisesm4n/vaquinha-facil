import 'package:flutter_test/flutter_test.dart';
import 'package:vaquinha_facil/core/calendar/calendar_date.dart';
import 'package:vaquinha_facil/features/relatorio/presentation/cubit/relatorios_cubit.dart';
import 'package:vaquinha_facil/features/vaquinhas/domain/usecases/observar_vaquinhas.dart';
import 'package:vaquinha_facil/shared/estado/carga.dart';

import '../../../helpers/fakes.dart';

void main() {
  late BancoFalso banco;
  setUp(() => banco = BancoFalso());
  tearDown(() => banco.fechar());

  RelatoriosCubit cubit() => RelatoriosCubit(
    ObservarVaquinhas(banco.vaquinhaRepo, banco.pagamentoRepo, relogio()),
  );

  test('separa ativas e encerradas e acompanha o banco', () async {
    banco.semear(
      v: [
        vaquinhaDeTeste(),
        vaquinhaDeTeste(
          id: 'v2',
          titulo: 'Rifa',
          encerradaEm: CalendarDate(2026, 11, 20),
        ),
      ],
    );
    final c = cubit();
    expect(c.state.carga, Carga.carregando);
    c.iniciar();
    await Future<void>.delayed(Duration.zero);
    expect(c.state.carga, Carga.pronto);
    expect(c.state.ativas.map((r) => r.vaquinha.id), ['v1']);
    expect(c.state.encerradas.map((r) => r.vaquinha.id), ['v2']);
    expect(c.state.vazio, isFalse);

    banco.vaquinhas.clear();
    banco.avisar();
    await Future<void>.delayed(Duration.zero);
    expect(c.state.vazio, isTrue);
    await c.close();
  });
}
