import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vaquinha_facil/app/app.dart';
import 'package:vaquinha_facil/app/di.dart';
import 'package:vaquinha_facil/core/calendar/clock.dart';
import 'package:vaquinha_facil/core/ids/gerador_id.dart';
import 'package:vaquinha_facil/features/cobranca/domain/gateways/cobranca_gateway.dart';
import 'package:vaquinha_facil/features/configuracoes/domain/entities/tamanho_texto.dart';
import 'package:vaquinha_facil/features/configuracoes/domain/gateways/arquivo_gateway.dart';
import 'package:vaquinha_facil/features/configuracoes/domain/gateways/versao_gateway.dart';
import 'package:vaquinha_facil/features/configuracoes/domain/repositories/backup_repository.dart';
import 'package:vaquinha_facil/features/configuracoes/domain/repositories/preferencias_repository.dart';
import 'package:vaquinha_facil/features/configuracoes/presentation/cubit/preferencias_cubit.dart';
import 'package:vaquinha_facil/features/pagamentos/domain/repositories/pagamento_repository.dart';
import 'package:vaquinha_facil/features/participantes/domain/gateways/contatos_gateway.dart';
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
  PreferenciasRepository? preferencias,
  ContatosGateway? contatos,
  ArquivoGateway? arquivos,
  BackupRepository? backup,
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
    )
    ..registerSingleton<PreferenciasRepository>(
      preferencias ?? PreferenciasRepositoryFalso(),
    )
    ..registerSingleton<ContatosGateway>(contatos ?? ContatosGatewayFalso())
    ..registerSingleton<ArquivoGateway>(arquivos ?? ArquivoGatewayFalso())
    ..registerSingleton<BackupRepository>(backup ?? BackupRepositoryFalso())
    ..registerSingleton<VersaoGateway>(VersaoGatewayFalso());
  registrarCasosDeUso();
  return b;
}

/// App de teste com as preferências globais, como o `main` monta.
///
/// Usa os casos de uso do `get_it`; a apresentação já conta como vista.
Widget appDeTeste(
  GoRouter router, {
  TamanhoTexto tamanho = TamanhoTexto.normal,
  PreferenciasCubit? preferencias,
}) => VaquinhaFacilComPreferencias(
  preferencias:
      preferencias ??
      PreferenciasCubit(
        getIt(),
        getIt(),
        PreferenciasState(tamanhoTexto: tamanho, onboardingVisto: true),
      ),
  router: router,
);
