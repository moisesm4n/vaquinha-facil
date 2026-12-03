import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vaquinha_facil/app/app.dart';
import 'package:vaquinha_facil/app/theme/app_text_scaler.dart';
import 'package:vaquinha_facil/app/theme/app_theme.dart';
import 'package:vaquinha_facil/features/configuracoes/domain/entities/tamanho_texto.dart';
import 'package:vaquinha_facil/l10n/gen/app_localizations.dart';

/// Largura da tela estreita que o app precisa suportar (Design 4.3).
const larguraMinima = 320.0;

extension PumpApp on WidgetTester {
  /// Monta [widget] com tema, textos pt-BR e escala de texto do app.
  ///
  /// [escalaSistema] simula a fonte do Android; [tamanho] é o de Ajustes.
  Future<void> pumpComTema(
    Widget widget, {
    TamanhoTexto tamanho = TamanhoTexto.normal,
    double escalaSistema = 1,
    ThemeData? tema,
    Size tela = const Size(larguraMinima, 640),
  }) async {
    view
      ..physicalSize = tela
      ..devicePixelRatio = 1;
    addTearDown(view.reset);
    await pumpWidget(
      MaterialApp(
        theme: tema ?? AppTheme.light,
        locale: VaquinhaFacilApp.locale,
        supportedLocales: const [VaquinhaFacilApp.locale],
        localizationsDelegates: const [
          AppLocalizations.delegate,
          ...GlobalMaterialLocalizations.delegates,
        ],
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context).copyWith(
            textScaler: AppTextScaler(
              sistema: TextScaler.linear(escalaSistema),
              fatorApp: tamanho.fator,
            ),
          ),
          child: child!,
        ),
        home: Scaffold(body: widget),
      ),
    );
    await pumpAndSettle();
  }
}
