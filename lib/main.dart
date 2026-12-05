import 'package:material_ui/material_ui.dart';
import 'package:vaquinha_facil/app/app.dart';
import 'package:vaquinha_facil/app/di.dart';
import 'package:vaquinha_facil/app/router.dart';
import 'package:vaquinha_facil/features/configuracoes/presentation/cubit/preferencias_cubit.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await configurarDependencias();
  // Lê antes do primeiro quadro: assim o onboarding e a fonte já entram certos.
  final preferencias = PreferenciasCubit(getIt(), getIt());
  await preferencias.carregar();
  final router = criarRouter(
    onboardingVisto: () => preferencias.state.onboardingVisto,
    atualizar: OnboardingListenable(preferencias),
  );
  runApp(
    VaquinhaFacilComPreferencias(preferencias: preferencias, router: router),
  );
}
