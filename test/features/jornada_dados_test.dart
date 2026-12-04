import 'package:flutter_test/flutter_test.dart';
import 'package:vaquinha_facil/core/calendar/calendar_date.dart';
import 'package:vaquinha_facil/core/database/app_database.dart';
import 'package:vaquinha_facil/core/errors/failure.dart';
import 'package:vaquinha_facil/features/pagamentos/data/datasources/pagamento_dao.dart';
import 'package:vaquinha_facil/features/pagamentos/data/repositories/pagamento_repository_impl.dart';
import 'package:vaquinha_facil/features/pagamentos/domain/entities/formulario_pagamento.dart';
import 'package:vaquinha_facil/features/pagamentos/domain/usecases/desfazer_pagamento.dart';
import 'package:vaquinha_facil/features/pagamentos/domain/usecases/registrar_pagamento.dart';
import 'package:vaquinha_facil/features/participantes/data/datasources/participante_dao.dart';
import 'package:vaquinha_facil/features/participantes/data/repositories/participante_repository_impl.dart';
import 'package:vaquinha_facil/features/participantes/domain/entities/formulario_participante.dart';
import 'package:vaquinha_facil/features/participantes/domain/usecases/adicionar_participante.dart';
import 'package:vaquinha_facil/features/relatorio/domain/usecases/observar_relatorio_periodo.dart';
import 'package:vaquinha_facil/features/vaquinhas/data/datasources/vaquinha_dao.dart';
import 'package:vaquinha_facil/features/vaquinhas/data/repositories/vaquinha_repository_impl.dart';
import 'package:vaquinha_facil/features/vaquinhas/domain/entities/formulario_vaquinha.dart';
import 'package:vaquinha_facil/features/vaquinhas/domain/usecases/criar_vaquinha.dart';
import 'package:vaquinha_facil/features/vaquinhas/domain/usecases/observar_vaquinhas.dart';

import '../helpers/banco_memoria.dart';
import '../helpers/fakes.dart';

/// Casos de uso sobre o banco real: criar, adicionar, pagar, desfazer.
void main() {
  late AppDatabase db;
  setUp(() => db = bancoEmMemoria());
  tearDown(() => db.close());

  test('HU-01 a HU-04 de ponta a ponta no SQLite', () async {
    final clock = relogio();
    final ids = IdsSequenciais();
    final vaquinhas = VaquinhaRepositoryImpl(VaquinhaDao(db));
    final participantes = ParticipanteRepositoryImpl(ParticipanteDao(db));
    final pagamentos = PagamentoRepositoryImpl(PagamentoDao(db));

    final v = (await CriarVaquinha(vaquinhas, clock, ids)(
      FormularioVaquinha(
        titulo: 'Oferta da igreja',
        dataRecorrencia: CalendarDate(2026, 11, 30),
      ),
    )).valorOuNulo!;
    final adicionar = AdicionarParticipante(
      vaquinhas,
      participantes,
      clock,
      ids,
    );
    final maria = (await adicionar(
      v.id,
      const FormularioParticipante(nome: 'Maria', telefone: '11987654321'),
    )).valorOuNulo!;
    await adicionar(
      v.id,
      const FormularioParticipante(nome: 'Ana', telefone: '11912345678'),
    );

    final relatorio = ObservarRelatorioPeriodo(vaquinhas, pagamentos, clock);
    final inicio = ObservarVaquinhas(vaquinhas, pagamentos, clock);
    final pagos = relatorio(v.id).map((r) => r.valorOuNulo!.resumo.pagos);
    final cartao = inicio().map((l) => l.valorOuNulo!.ativas.single.pagos);
    final esperado = expectLater(pagos, emitsInOrder([0, 1, 0]));
    final esperadoCartao = expectLater(cartao, emitsInOrder([0, 1, 0]));
    await Future<void>.delayed(Duration.zero);

    final registrar = RegistrarPagamento(
      vaquinhas,
      participantes,
      pagamentos,
      clock,
      ids,
    );
    final formulario = FormularioPagamento(dataPagamento: hojeDosTestes);
    final g = (await registrar(maria.id, 1, formulario)).valorOuNulo!;
    final repetido = await registrar(maria.id, 1, formulario);
    expect((repetido.falhaOuNula! as PagamentoJaExiste).pagamentoId, g.id);

    await Future<void>.delayed(const Duration(milliseconds: 10));
    await DesfazerPagamento(pagamentos)(g.id);
    await esperado;
    await esperadoCartao;
  });
}
