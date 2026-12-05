import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vaquinha_facil/app/theme/app_text_scaler.dart';
import 'package:vaquinha_facil/app/theme/app_theme.dart';
import 'package:vaquinha_facil/features/configuracoes/domain/entities/tamanho_texto.dart';
import 'package:vaquinha_facil/features/configuracoes/presentation/cubit/preferencias_cubit.dart';
import 'package:vaquinha_facil/l10n/gen/app_localizations.dart';

/// Raiz do app: tema, localização pt-BR, rotas e tamanho de texto.
class VaquinhaFacilApp extends StatelessWidget {
  /// Cria o app com o [router] dado.
  const new({
    required this.router,
    super.key,
    this.tamanhoTexto = TamanhoTexto.normal,
  });

  /// Rotas do SDD 7.1.
  final GoRouter router;

  /// Tamanho de texto escolhido em Ajustes (RF-36).
  final TamanhoTexto tamanhoTexto;

  /// Idioma único do app.
  static const locale = Locale('pt', 'BR');

  @override
  Widget build(BuildContext context) {
    return MaterialApp.router(
      onGenerateTitle: (context) => AppLocalizations.of(context).appTitulo,
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      darkTheme: AppTheme.dark,
      locale: locale,
      supportedLocales: const [locale],
      localizationsDelegates: const [
        AppLocalizations.delegate,
        ...GlobalMaterialLocalizations.delegates,
      ],
      routerConfig: router,
      builder: (context, child) {
        final midia = MediaQuery.of(context);
        return MediaQuery(
          data: midia.copyWith(
            textScaler: AppTextScaler(
              sistema: midia.textScaler,
              fatorApp: tamanhoTexto.fator,
            ),
          ),
          child: child!,
        );
      },
    );
  }
}

/// App com as preferências globais: o tamanho do texto muda na hora (RF-36).
class VaquinhaFacilComPreferencias extends StatelessWidget {
  /// Cria o app sobre o [preferencias] já carregado.
  const new({required this.preferencias, required this.router, super.key});

  /// Preferências do aparelho, acima do `MaterialApp` (SDD 7.2).
  final PreferenciasCubit preferencias;

  /// Rotas do SDD 7.1.
  final GoRouter router;

  @override
  Widget build(BuildContext context) {
    return BlocProvider.value(
      value: preferencias,
      child: BlocSelector<PreferenciasCubit, PreferenciasState, TamanhoTexto>(
        selector: (s) => s.tamanhoTexto,
        builder: (_, tamanho) =>
            VaquinhaFacilApp(router: router, tamanhoTexto: tamanho),
      ),
    );
  }
}
