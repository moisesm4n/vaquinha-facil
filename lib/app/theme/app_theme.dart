import 'package:material_ui/material_ui.dart';
import 'package:vaquinha_facil/app/theme/app_tokens.dart';
import 'package:vaquinha_facil/app/theme/status_colors.dart';

/// Tema Material 3 montado com os tokens do Design (seções 4 e 8.1).
abstract final class AppTheme {
  /// Esquema de cores do tema claro (padrão).
  static const lightScheme = ColorScheme(
    brightness: Brightness.light,
    primary: Color(0xFF1F4FA3),
    onPrimary: Color(0xFFFFFFFF),
    primaryContainer: Color(0xFFD9E2FF),
    onPrimaryContainer: Color(0xFF0A2A66),
    secondary: Color(0xFF1F4FA3),
    onSecondary: Color(0xFFFFFFFF),
    error: Color(0xFFB3261E),
    onError: Color(0xFFFFFFFF),
    errorContainer: Color(0xFFFCE3E0),
    onErrorContainer: Color(0xFF7A1712),
    surface: Color(0xFFF7F8FB),
    onSurface: Color(0xFF1B1C1F),
    onSurfaceVariant: Color(0xFF44474F),
    surfaceContainerLowest: Color(0xFFFFFFFF),
    surfaceContainer: Color(0xFFEEF0F5),
    outline: Color(0xFF74777F),
    outlineVariant: Color(0xFFC4C6D0),
    inverseSurface: Color(0xFF303034),
    onInverseSurface: Color(0xFFF2F0F4),
    inversePrimary: Color(0xFFADC6FF),
  );

  /// Esquema de cores do tema escuro (segue o sistema).
  static const darkScheme = ColorScheme(
    brightness: Brightness.dark,
    primary: Color(0xFFADC6FF),
    onPrimary: Color(0xFF002E6B),
    primaryContainer: Color(0xFF0A2A66),
    onPrimaryContainer: Color(0xFFD9E2FF),
    secondary: Color(0xFFADC6FF),
    onSecondary: Color(0xFF002E6B),
    error: Color(0xFFFFB4AB),
    onError: Color(0xFF690005),
    errorContainer: Color(0xFF5C1410),
    onErrorContainer: Color(0xFFFFDAD5),
    surface: Color(0xFF121316),
    onSurface: Color(0xFFE3E2E6),
    onSurfaceVariant: Color(0xFFC4C6D0),
    surfaceContainerLowest: Color(0xFF0D0E11),
    surfaceContainer: Color(0xFF1E2023),
    outline: Color(0xFF8E9099),
    outlineVariant: Color(0xFF44474F),
    inverseSurface: Color(0xFFE3E2E6),
    onInverseSurface: Color(0xFF303034),
    inversePrimary: Color(0xFF1F4FA3),
  );

  /// Estilos de texto; nenhum abaixo de 18 sp (RNF-01).
  static const textTheme = TextTheme(
    headlineMedium: TextStyle(
      fontSize: 28,
      height: 36 / 28,
      fontWeight: FontWeight.w700,
    ),
    headlineSmall: TextStyle(
      fontSize: 26,
      height: 32 / 26,
      fontWeight: FontWeight.w700,
    ),
    titleLarge: TextStyle(
      fontSize: 22,
      height: 28 / 22,
      fontWeight: FontWeight.w700,
    ),
    titleMedium: TextStyle(
      fontSize: 20,
      height: 28 / 20,
      fontWeight: FontWeight.w600,
    ),
    titleSmall: TextStyle(
      fontSize: 18,
      height: 24 / 18,
      fontWeight: FontWeight.w600,
    ),
    bodyLarge: TextStyle(fontSize: 18, height: 26 / 18),
    bodyMedium: TextStyle(fontSize: 18, height: 26 / 18),
    bodySmall: TextStyle(fontSize: 18, height: 24 / 18),
    labelLarge: TextStyle(
      fontSize: 18,
      height: 24 / 18,
      fontWeight: FontWeight.w600,
    ),
    labelMedium: TextStyle(
      fontSize: 18,
      height: 24 / 18,
      fontWeight: FontWeight.w600,
    ),
    labelSmall: TextStyle(
      fontSize: 18,
      height: 24 / 18,
      fontWeight: FontWeight.w600,
    ),
    displayLarge: TextStyle(fontSize: 57, height: 64 / 57),
    displayMedium: TextStyle(fontSize: 45, height: 52 / 45),
    displaySmall: TextStyle(fontSize: 36, height: 44 / 36),
    headlineLarge: TextStyle(
      fontSize: 32,
      height: 40 / 32,
      fontWeight: FontWeight.w700,
    ),
  );

  /// Tema claro.
  static ThemeData get light => _build(lightScheme, StatusColors.light);

  /// Tema escuro.
  static ThemeData get dark => _build(darkScheme, StatusColors.dark);

  static ThemeData _build(ColorScheme scheme, StatusColors status) {
    const minimo = Size(AppSizes.touch, AppSizes.touch);
    const padding = EdgeInsets.symmetric(horizontal: AppSpacing.lg);
    const formaControle = RoundedRectangleBorder(
      borderRadius: BorderRadius.all(Radius.circular(AppRadius.control)),
    );
    final rotulo = textTheme.labelLarge;

    OutlineInputBorder borda(Color cor, double largura) => OutlineInputBorder(
      borderRadius: const BorderRadius.all(Radius.circular(AppRadius.control)),
      borderSide: BorderSide(color: cor, width: largura),
    );

    return ThemeData(
      colorScheme: scheme,
      textTheme: textTheme.apply(
        bodyColor: scheme.onSurface,
        displayColor: scheme.onSurface,
      ),
      scaffoldBackgroundColor: scheme.surface,
      materialTapTargetSize: MaterialTapTargetSize.padded,
      extensions: [status],
      appBarTheme: AppBarTheme(
        backgroundColor: scheme.surface,
        foregroundColor: scheme.onSurface,
        surfaceTintColor: Colors.transparent,
        titleTextStyle: textTheme.titleLarge?.copyWith(color: scheme.onSurface),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: minimo,
          padding: padding,
          shape: formaControle,
          textStyle: rotulo,
          iconSize: AppSizes.icon,
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: minimo,
          padding: padding,
          shape: formaControle,
          textStyle: rotulo,
          iconSize: AppSizes.icon,
          side: BorderSide(color: scheme.outline, width: AppSizes.borda),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          minimumSize: minimo,
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
          shape: formaControle,
          textStyle: rotulo,
          iconSize: AppSizes.icon,
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          minimumSize: minimo,
          padding: padding,
          shape: formaControle,
          textStyle: rotulo,
        ),
      ),
      segmentedButtonTheme: SegmentedButtonThemeData(
        style: SegmentedButton.styleFrom(
          minimumSize: minimo,
          textStyle: rotulo,
          side: BorderSide(color: scheme.outline, width: AppSizes.borda),
          selectedBackgroundColor: scheme.primaryContainer,
          selectedForegroundColor: scheme.onPrimaryContainer,
          // Travado (RN-05) segue legível; os 38% padrão não chegam a 4,5:1.
          disabledForegroundColor: scheme.onSurfaceVariant,
          disabledBackgroundColor: scheme.surfaceContainerHighest,
        ),
      ),
      iconButtonTheme: IconButtonThemeData(
        style: IconButton.styleFrom(minimumSize: minimo),
      ),
      cardTheme: CardThemeData(
        color: scheme.surfaceContainerLowest,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: const BorderRadius.all(Radius.circular(AppRadius.card)),
          side: BorderSide(color: scheme.outlineVariant),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: scheme.surfaceContainerLowest,
        constraints: const BoxConstraints(minHeight: AppSizes.touch),
        contentPadding: const EdgeInsets.all(AppSpacing.md),
        hintStyle: textTheme.bodyLarge?.copyWith(
          color: scheme.onSurfaceVariant,
        ),
        helperStyle: textTheme.bodySmall?.copyWith(
          color: scheme.onSurfaceVariant,
        ),
        errorStyle: textTheme.bodySmall?.copyWith(color: scheme.error),
        helperMaxLines: 4,
        errorMaxLines: 4,
        border: borda(scheme.outline, AppSizes.borda),
        enabledBorder: borda(scheme.outline, AppSizes.borda),
        focusedBorder: borda(scheme.primary, AppSizes.bordaFoco),
        errorBorder: borda(scheme.error, AppSizes.bordaErro),
        focusedErrorBorder: borda(scheme.error, AppSizes.bordaFoco),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: scheme.surfaceContainerLowest,
        elevation: 3,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.all(Radius.circular(AppRadius.sheet)),
        ),
        titleTextStyle: textTheme.titleLarge?.copyWith(color: scheme.onSurface),
        contentTextStyle: textTheme.bodyLarge?.copyWith(
          color: scheme.onSurface,
        ),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: scheme.surfaceContainerLowest,
        elevation: 1,
        showDragHandle: false,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(
            top: Radius.circular(AppRadius.sheet),
          ),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: scheme.inverseSurface,
        contentTextStyle: textTheme.bodyLarge?.copyWith(
          color: scheme.onInverseSurface,
        ),
        actionTextColor: scheme.inversePrimary,
        elevation: 3,
        insetPadding: const EdgeInsets.all(AppSpacing.md),
      ),
      progressIndicatorTheme: ProgressIndicatorThemeData(
        color: status.pago,
        linearTrackColor: scheme.outlineVariant,
        linearMinHeight: AppSizes.progress,
      ),
      dividerTheme: DividerThemeData(color: scheme.outlineVariant, space: 1),
    );
  }
}
