import 'package:vaquinha_facil/app/di.dart';
import 'package:vaquinha_facil/core/calendar/clock.dart';
import 'package:vaquinha_facil/core/ids/gerador_id.dart';
import 'package:vaquinha_facil/features/cobranca/domain/gateways/cobranca_gateway.dart';
import 'package:vaquinha_facil/features/pagamentos/domain/repositories/pagamento_repository.dart';
import 'package:vaquinha_facil/features/participantes/domain/repositories/participante_repository.dart';
import 'package:vaquinha_facil/features/vaquinhas/domain/repositories/vaquinha_repository.dart';

import 'fakes.dart';

/// Registra no `get_it` os casos de uso das telas sobre o [banco] falso.
///
/// As telas reais rodam nos testes de widget sem SQLite nem timers do Drift.
/// Os gateways falsos anotam o que receberiam em vez de abrir outro app.
Future<BancoFalso> configurarComFakes({
  BancoFalso? banco,
  Clock? clock,
  CobrancaGateway? cobranca,
  CompartilhamentoGateway? compartilhamento,
}) async {
  final b = banco ?? BancoFalso();
  await getIt.reset();
  getIt
    ..registerSingleton<Clock>(clock ?? relogio())
    ..registerSingleton<GeradorId>(IdsSequenciais())
    ..registerSingleton<VaquinhaRepository>(b.vaquinhaRepo)
    ..registerSingleton<ParticipanteRepository>(b.participanteRepo)
    ..registerSingleton<PagamentoRepository>(b.pagamentoRepo)
    ..registerSingleton<CobrancaGateway>(cobranca ?? CobrancaGatewayFalso())
    ..registerSingleton<CompartilhamentoGateway>(
      compartilhamento ?? CompartilhamentoGatewayFalso(),
    );
  registrarCasosDeUso();
  return b;
}
