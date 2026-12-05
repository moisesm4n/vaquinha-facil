import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vaquinha_facil/app/app.dart';
import 'package:vaquinha_facil/app/di.dart';
import 'package:vaquinha_facil/app/observabilidade/registro_bloc_observer.dart';
import 'package:vaquinha_facil/app/observabilidade/tela_atual.dart';
import 'package:vaquinha_facil/app/router.dart';
import 'package:vaquinha_facil/core/errors/error_reporter.dart';
import 'package:vaquinha_facil/features/configuracoes/presentation/cubit/preferencias_cubit.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final tela = TelaAtualObserver();
  Erros.instalar(const ConsoleErrorReporter(), telaAtual: () => tela.nome);
  if (kDebugMode) Bloc.observer = const RegistroBlocObserver();
  await configurarDependencias();
  // Lê antes do primeiro quadro: assim o onboarding e a fonte já entram certos.
  final preferencias = PreferenciasCubit(getIt(), getIt());
  await preferencias.carregar();
  final router = criarRouter(
    onboardingVisto: () => preferencias.state.onboardingVisto,
    atualizar: OnboardingListenable(preferencias),
    observers: [tela],
  );
  runApp(
    VaquinhaFacilComPreferencias(preferencias: preferencias, router: router),
  );
}
