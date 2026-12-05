import 'package:material_ui/material_ui.dart';
import 'package:vaquinha_facil/app/app.dart';
import 'package:vaquinha_facil/app/di.dart';
import 'package:vaquinha_facil/app/router.dart';
import 'package:vaquinha_facil/features/configuracoes/presentation/cubit/preferencias_cubit.dart';

/// Monta o app como o `main` e os testes de integração o abrem.
///
/// Lê as preferências antes do primeiro quadro: assim o onboarding e a
/// fonte já entram certos. Espera o `get_it` configurado.
Future<Widget> montarApp({List<NavigatorObserver>? observers}) async {
  final preferencias = PreferenciasCubit(getIt(), getIt());
  await preferencias.carregar();
  final router = criarRouter(
    onboardingVisto: () => preferencias.state.onboardingVisto,
    atualizar: OnboardingListenable(preferencias),
    observers: observers,
  );
  return VaquinhaFacilComPreferencias(
    preferencias: preferencias,
    router: router,
  );
}
