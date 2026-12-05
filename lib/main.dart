import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vaquinha_facil/app/di.dart';
import 'package:vaquinha_facil/app/inicializacao.dart';
import 'package:vaquinha_facil/app/observabilidade/ganchos_de_erro.dart';
import 'package:vaquinha_facil/app/observabilidade/registro_bloc_observer.dart';
import 'package:vaquinha_facil/app/observabilidade/tela_atual.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final tela = TelaAtualObserver();
  instalarGanchosDeErro(
    const ConsoleErrorReporter(),
    telaAtual: () => tela.nome,
  );
  if (kDebugMode) Bloc.observer = const RegistroBlocObserver();
  await configurarDependencias();
  runApp(await montarApp(observers: [tela]));
}
