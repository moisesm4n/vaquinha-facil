import 'package:vaquinha_facil/app/di.dart';
import 'package:vaquinha_facil/core/calendar/clock.dart';
import 'package:vaquinha_facil/core/ids/gerador_id.dart';
import 'package:vaquinha_facil/features/cobranca/domain/gateways/cobranca_gateway.dart';
import 'package:vaquinha_facil/features/cobranca/domain/usecases/cobrar_participante.dart';
import 'package:vaquinha_facil/features/cobranca/domain/usecases/gerar_mensagem_cobranca.dart';
import 'package:vaquinha_facil/features/pagamentos/domain/repositories/pagamento_repository.dart';
import 'package:vaquinha_facil/features/pagamentos/domain/usecases/desfazer_pagamento.dart';
import 'package:vaquinha_facil/features/pagamentos/domain/usecases/editar_pagamento.dart';
import 'package:vaquinha_facil/features/pagamentos/domain/usecases/obter_pagamento_do_periodo.dart';
import 'package:vaquinha_facil/features/pagamentos/domain/usecases/registrar_pagamento.dart';
import 'package:vaquinha_facil/features/participantes/domain/repositories/participante_repository.dart';
import 'package:vaquinha_facil/features/participantes/domain/usecases/adicionar_participante.dart';
import 'package:vaquinha_facil/features/participantes/domain/usecases/editar_participante.dart';
import 'package:vaquinha_facil/features/participantes/domain/usecases/obter_participante.dart';
import 'package:vaquinha_facil/features/participantes/domain/usecases/remover_participante.dart';
import 'package:vaquinha_facil/features/participantes/domain/usecases/verificar_adicao_participante.dart';
import 'package:vaquinha_facil/features/relatorio/domain/usecases/observar_relatorio_periodo.dart';
import 'package:vaquinha_facil/features/relatorio/domain/usecases/obter_historico_participante.dart';
import 'package:vaquinha_facil/features/vaquinhas/domain/repositories/vaquinha_repository.dart';
import 'package:vaquinha_facil/features/vaquinhas/domain/usecases/criar_vaquinha.dart';
import 'package:vaquinha_facil/features/vaquinhas/domain/usecases/editar_vaquinha.dart';
import 'package:vaquinha_facil/features/vaquinhas/domain/usecases/encerrar_vaquinha.dart';
import 'package:vaquinha_facil/features/vaquinhas/domain/usecases/excluir_vaquinha.dart';
import 'package:vaquinha_facil/features/vaquinhas/domain/usecases/observar_vaquinhas.dart';
import 'package:vaquinha_facil/features/vaquinhas/domain/usecases/obter_vaquinha.dart';
import 'package:vaquinha_facil/features/vaquinhas/domain/usecases/reabrir_vaquinha.dart';

import 'fakes.dart';

/// Registra no `get_it` os casos de uso das telas sobre o [banco] falso.
///
/// As telas reais rodam nos testes de widget sem SQLite nem timers do Drift.
/// O [cobranca] falso anota as mensagens em vez de abrir o WhatsApp.
Future<BancoFalso> configurarComFakes({
  BancoFalso? banco,
  Clock? clock,
  CobrancaGateway? cobranca,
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
    ..registerFactory(() => CriarVaquinha(getIt(), getIt(), getIt()))
    ..registerFactory(() => EditarVaquinha(getIt(), getIt()))
    ..registerFactory(() => EncerrarVaquinha(getIt(), getIt()))
    ..registerFactory(() => ReabrirVaquinha(getIt(), getIt()))
    ..registerFactory(() => ExcluirVaquinha(getIt()))
    ..registerFactory(() => ObterVaquinha(getIt()))
    ..registerFactory(() => ObservarVaquinhas(getIt(), getIt(), getIt()))
    ..registerFactory(
      () => AdicionarParticipante(getIt(), getIt(), getIt(), getIt()),
    )
    ..registerFactory(() => EditarParticipante(getIt()))
    ..registerFactory(() => ObterParticipante(getIt()))
    ..registerFactory(() => RemoverParticipante(getIt(), getIt()))
    ..registerFactory(
      () => VerificarAdicaoParticipante(getIt(), getIt(), getIt()),
    )
    ..registerFactory(() => ObservarRelatorioPeriodo(getIt(), getIt(), getIt()))
    ..registerFactory(
      () => RegistrarPagamento(getIt(), getIt(), getIt(), getIt(), getIt()),
    )
    ..registerFactory(() => EditarPagamento(getIt(), getIt()))
    ..registerFactory(() => DesfazerPagamento(getIt()))
    ..registerFactory(
      () => ObterPagamentoDoPeriodo(getIt(), getIt(), getIt(), getIt()),
    )
    ..registerFactory(() => GerarMensagemCobranca(getIt(), getIt(), getIt()))
    ..registerFactory(() => CobrarParticipante(getIt(), getIt()))
    ..registerFactory(
      () => ObterHistoricoParticipante(getIt(), getIt(), getIt(), getIt()),
    );
  return b;
}
