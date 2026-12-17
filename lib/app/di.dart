import 'package:get_it/get_it.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:vaquinha_facil/core/calendar/clock.dart';
import 'package:vaquinha_facil/core/database/app_database.dart';
import 'package:vaquinha_facil/core/ids/gerador_id.dart';
import 'package:vaquinha_facil/features/cobranca/data/gateways/cobranca_gateway_impl.dart';
import 'package:vaquinha_facil/features/cobranca/domain/gateways/cobranca_gateway.dart';
import 'package:vaquinha_facil/features/cobranca/domain/usecases/cobrar_participante.dart';
import 'package:vaquinha_facil/features/cobranca/domain/usecases/gerar_mensagem_cobranca.dart';
import 'package:vaquinha_facil/features/cobranca/domain/usecases/modelo_mensagem.dart';
import 'package:vaquinha_facil/features/cobranca/domain/usecases/montar_fila_cobranca.dart';
import 'package:vaquinha_facil/features/configuracoes/data/gateways/arquivo_gateway_impl.dart';
import 'package:vaquinha_facil/features/configuracoes/data/gateways/versao_gateway_impl.dart';
import 'package:vaquinha_facil/features/configuracoes/data/repositories/backup_repository_impl.dart';
import 'package:vaquinha_facil/features/configuracoes/data/repositories/preferencias_repository_impl.dart';
import 'package:vaquinha_facil/features/configuracoes/domain/gateways/arquivo_gateway.dart';
import 'package:vaquinha_facil/features/configuracoes/domain/gateways/versao_gateway.dart';
import 'package:vaquinha_facil/features/configuracoes/domain/repositories/backup_repository.dart';
import 'package:vaquinha_facil/features/configuracoes/domain/repositories/preferencias_repository.dart';
import 'package:vaquinha_facil/features/configuracoes/domain/usecases/backup.dart';
import 'package:vaquinha_facil/features/configuracoes/domain/usecases/obter_versao.dart';
import 'package:vaquinha_facil/features/configuracoes/domain/usecases/preferencias.dart';
import 'package:vaquinha_facil/features/pagamentos/data/datasources/pagamento_dao.dart';
import 'package:vaquinha_facil/features/pagamentos/data/repositories/pagamento_repository_impl.dart';
import 'package:vaquinha_facil/features/pagamentos/domain/repositories/pagamento_repository.dart';
import 'package:vaquinha_facil/features/pagamentos/domain/usecases/desfazer_pagamento.dart';
import 'package:vaquinha_facil/features/pagamentos/domain/usecases/editar_pagamento.dart';
import 'package:vaquinha_facil/features/pagamentos/domain/usecases/observar_contribuicoes.dart';
import 'package:vaquinha_facil/features/pagamentos/domain/usecases/obter_pagamento_do_periodo.dart';
import 'package:vaquinha_facil/features/pagamentos/domain/usecases/registrar_pagamento.dart';
import 'package:vaquinha_facil/features/participantes/data/datasources/participante_dao.dart';
import 'package:vaquinha_facil/features/participantes/data/gateways/contatos_gateway_impl.dart';
import 'package:vaquinha_facil/features/participantes/data/repositories/participante_repository_impl.dart';
import 'package:vaquinha_facil/features/participantes/domain/gateways/contatos_gateway.dart';
import 'package:vaquinha_facil/features/participantes/domain/repositories/participante_repository.dart';
import 'package:vaquinha_facil/features/participantes/domain/usecases/adicionar_participante.dart';
import 'package:vaquinha_facil/features/participantes/domain/usecases/editar_participante.dart';
import 'package:vaquinha_facil/features/participantes/domain/usecases/escolher_contato.dart';
import 'package:vaquinha_facil/features/participantes/domain/usecases/obter_participante.dart';
import 'package:vaquinha_facil/features/participantes/domain/usecases/remover_participante.dart';
import 'package:vaquinha_facil/features/participantes/domain/usecases/verificar_adicao_participante.dart';
import 'package:vaquinha_facil/features/relatorio/domain/usecases/compartilhar_relatorio.dart';
import 'package:vaquinha_facil/features/relatorio/domain/usecases/observar_relatorio_geral.dart';
import 'package:vaquinha_facil/features/relatorio/domain/usecases/observar_relatorio_periodo.dart';
import 'package:vaquinha_facil/features/relatorio/domain/usecases/obter_historico_participante.dart';
import 'package:vaquinha_facil/features/vaquinhas/data/datasources/vaquinha_dao.dart';
import 'package:vaquinha_facil/features/vaquinhas/data/repositories/vaquinha_repository_impl.dart';
import 'package:vaquinha_facil/features/vaquinhas/domain/repositories/vaquinha_repository.dart';
import 'package:vaquinha_facil/features/vaquinhas/domain/usecases/criar_vaquinha.dart';
import 'package:vaquinha_facil/features/vaquinhas/domain/usecases/editar_vaquinha.dart';
import 'package:vaquinha_facil/features/vaquinhas/domain/usecases/encerrar_vaquinha.dart';
import 'package:vaquinha_facil/features/vaquinhas/domain/usecases/excluir_vaquinha.dart';
import 'package:vaquinha_facil/features/vaquinhas/domain/usecases/observar_vaquinhas.dart';
import 'package:vaquinha_facil/features/vaquinhas/domain/usecases/obter_vaquinha.dart';
import 'package:vaquinha_facil/features/vaquinhas/domain/usecases/reabrir_vaquinha.dart';

/// Contêiner de dependências do app.
final GetIt getIt = GetIt.instance;

/// Composition root: único lugar que conhece as implementações concretas.
///
/// Os parâmetros trocam relógio, banco, preferências, ids e os gateways
/// de cobrança, compartilhamento, contatos, arquivos e versão nos testes.
Future<void> configurarDependencias({
  Clock? clock,
  AppDatabase Function()? banco,
  SharedPreferencesAsync? preferencias,
  GeradorId? ids,
  CobrancaGateway? cobranca,
  CompartilhamentoGateway? compartilhamento,
  ContatosGateway? contatos,
  ArquivoGateway? arquivos,
  VersaoGateway? versao,
}) async {
  await getIt.reset();
  getIt
    ..registerSingleton<Clock>(clock ?? const SystemClock())
    ..registerSingleton<GeradorId>(ids ?? const UuidGeradorId())
    ..registerLazySingleton<AppDatabase>(
      banco ?? AppDatabase.new,
      dispose: (db) => db.close(),
    )
    ..registerLazySingleton<PreferenciasRepository>(
      () =>
          PreferenciasRepositoryImpl(preferencias ?? SharedPreferencesAsync()),
    )
    ..registerLazySingleton<VaquinhaRepository>(
      () => VaquinhaRepositoryImpl(VaquinhaDao(getIt())),
    )
    ..registerLazySingleton<ParticipanteRepository>(
      () => ParticipanteRepositoryImpl(ParticipanteDao(getIt())),
    )
    ..registerLazySingleton<PagamentoRepository>(
      () => PagamentoRepositoryImpl(PagamentoDao(getIt())),
    )
    ..registerSingleton<CobrancaGateway>(
      cobranca ?? const CobrancaGatewayImpl(),
    )
    ..registerSingleton<CompartilhamentoGateway>(
      compartilhamento ?? const CompartilhamentoGatewayImpl(),
    )
    ..registerSingleton<ContatosGateway>(
      contatos ?? const ContatosGatewayImpl(),
    )
    ..registerSingleton<ArquivoGateway>(arquivos ?? const ArquivoGatewayImpl())
    ..registerSingleton<VersaoGateway>(versao ?? const VersaoGatewayImpl())
    ..registerLazySingleton<BackupRepository>(
      () => BackupRepositoryImpl(getIt()),
    );
  registrarCasosDeUso();
}

/// Registra os casos de uso sobre os repositórios e gateways já registrados.
///
/// Os testes de tela chamam direto, depois de registrar os dublês.
void registrarCasosDeUso() {
  getIt
    ..registerFactory(() => CriarVaquinha(getIt(), getIt(), getIt()))
    ..registerFactory(() => EditarVaquinha(getIt(), getIt(), getIt()))
    ..registerFactory(() => EncerrarVaquinha(getIt(), getIt()))
    ..registerFactory(() => ReabrirVaquinha(getIt(), getIt()))
    ..registerFactory(() => ExcluirVaquinha(getIt()))
    ..registerFactory(() => ObterVaquinha(getIt()))
    ..registerFactory(
      () => ObterParticipante(getIt(), getIt(), getIt(), getIt()),
    )
    ..registerFactory(
      () => VerificarAdicaoParticipante(getIt(), getIt(), getIt()),
    )
    ..registerFactory(() => ObservarVaquinhas(getIt(), getIt(), getIt()))
    ..registerFactory(
      () => AdicionarParticipante(getIt(), getIt(), getIt(), getIt()),
    )
    ..registerFactory(
      () => EditarParticipante(getIt(), getIt(), getIt(), getIt()),
    )
    ..registerFactory(() => EscolherContato(getIt()))
    ..registerFactory(() => RemoverParticipante(getIt(), getIt()))
    ..registerFactory(
      () => RegistrarPagamento(getIt(), getIt(), getIt(), getIt(), getIt()),
    )
    ..registerFactory(() => EditarPagamento(getIt(), getIt()))
    ..registerFactory(() => DesfazerPagamento(getIt()))
    ..registerFactory(() => ObservarContribuicoes(getIt(), getIt(), getIt()))
    ..registerFactory(
      () => ObterPagamentoDoPeriodo(getIt(), getIt(), getIt(), getIt()),
    )
    ..registerFactory(() => ObservarRelatorioPeriodo(getIt(), getIt(), getIt()))
    ..registerFactory(() => ObservarRelatorioGeral(getIt(), getIt(), getIt()))
    ..registerFactory(
      () => ObterHistoricoParticipante(getIt(), getIt(), getIt(), getIt()),
    )
    ..registerFactory(
      () => GerarMensagemCobranca(getIt(), getIt(), getIt(), getIt()),
    )
    ..registerFactory(() => CobrarParticipante(getIt(), getIt()))
    ..registerFactory(() => MontarFilaCobranca(getIt()))
    ..registerFactory(() => CompartilharRelatorio(getIt(), getIt()))
    ..registerFactory(() => ObterModeloMensagem(getIt(), getIt(), getIt()))
    ..registerFactory(() => SalvarModeloMensagem(getIt()))
    ..registerFactory(() => ObterPreferencias(getIt()))
    ..registerFactory(() => SalvarPreferencias(getIt()))
    ..registerFactory(() => ExportarBackup(getIt(), getIt(), getIt()))
    ..registerFactory(() => EscolherBackup(getIt(), getIt()))
    ..registerFactory(() => RestaurarBackup(getIt()))
    ..registerFactory(() => ObterVersao(getIt()));
}
