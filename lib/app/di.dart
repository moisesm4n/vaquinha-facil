import 'package:get_it/get_it.dart';
import 'package:vaquinha_facil/core/calendar/clock.dart';

/// Contêiner de dependências do app.
final GetIt getIt = GetIt.instance;

/// Composition root: único lugar que conhece as implementações concretas.
///
/// [clock] permite fixar "hoje" nos testes.
Future<void> configurarDependencias({Clock? clock}) async {
  await getIt.reset();
  getIt.registerSingleton<Clock>(clock ?? const SystemClock());
}
