import 'package:material_ui/material_ui.dart';
import 'package:vaquinha_facil/app/app.dart';
import 'package:vaquinha_facil/app/di.dart';
import 'package:vaquinha_facil/app/router.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await configurarDependencias();
  // A flag de onboarding vem das preferências na fase 5 (RF-37).
  final router = criarRouter(onboardingVisto: () => true);
  runApp(VaquinhaFacilApp(router: router));
}
