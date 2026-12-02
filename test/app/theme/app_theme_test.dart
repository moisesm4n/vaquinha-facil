import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vaquinha_facil/app/theme/app_theme.dart';
import 'package:vaquinha_facil/app/theme/status_colors.dart';

/// Razão de contraste da WCAG 2.2 entre duas cores opacas.
double contraste(Color a, Color b) {
  final (claro, escuro) = a.computeLuminance() > b.computeLuminance()
      ? (a, b)
      : (b, a);
  return (claro.computeLuminance() + 0.05) / (escuro.computeLuminance() + 0.05);
}

void main() {
  for (final (nome, tema) in [
    ('claro', AppTheme.light),
    ('escuro', AppTheme.dark),
  ]) {
    group('tema $nome', () {
      test('nenhum estilo de texto abaixo de 18 sp (RNF-01)', () {
        final t = tema.textTheme;
        final estilos = {
          'displayLarge': t.displayLarge,
          'displayMedium': t.displayMedium,
          'displaySmall': t.displaySmall,
          'headlineLarge': t.headlineLarge,
          'headlineMedium': t.headlineMedium,
          'headlineSmall': t.headlineSmall,
          'titleLarge': t.titleLarge,
          'titleMedium': t.titleMedium,
          'titleSmall': t.titleSmall,
          'bodyLarge': t.bodyLarge,
          'bodyMedium': t.bodyMedium,
          'bodySmall': t.bodySmall,
          'labelLarge': t.labelLarge,
          'labelMedium': t.labelMedium,
          'labelSmall': t.labelSmall,
        };
        for (final MapEntry(:key, :value) in estilos.entries) {
          expect(value?.fontSize, greaterThanOrEqualTo(18), reason: key);
        }
      });

      test('botões com alvo mínimo de 56 × 56 dp (RNF-02)', () {
        const minimo = Size(56, 56);
        final estilos = {
          'filled': tema.filledButtonTheme.style,
          'outlined': tema.outlinedButtonTheme.style,
          'text': tema.textButtonTheme.style,
          'elevated': tema.elevatedButtonTheme.style,
          'icon': tema.iconButtonTheme.style,
        };
        for (final MapEntry(:key, :value) in estilos.entries) {
          expect(value?.minimumSize?.resolve({}), minimo, reason: key);
        }
        expect(tema.materialTapTargetSize, MaterialTapTargetSize.padded);
      });

      test('pares de texto com contraste de 4,5:1 ou mais (RNF-03)', () {
        final s = tema.colorScheme;
        final status = tema.extension<StatusColors>()!;
        final pares = {
          'onSurface/surface': (s.onSurface, s.surface),
          'onSurfaceVariant/surface': (s.onSurfaceVariant, s.surface),
          'onSurface/surfaceContainer': (s.onSurface, s.surfaceContainer),
          'onPrimary/primary': (s.onPrimary, s.primary),
          'primary/surface': (s.primary, s.surface),
          'onPrimaryContainer': (s.onPrimaryContainer, s.primaryContainer),
          'onError/error': (s.onError, s.error),
          'onErrorContainer': (s.onErrorContainer, s.errorContainer),
          'onInverseSurface': (s.onInverseSurface, s.inverseSurface),
          'inversePrimary/inverseSurface': (s.inversePrimary, s.inverseSurface),
          'pago/card': (status.pago, s.surfaceContainerLowest),
          'pendente/card': (status.pendente, s.surfaceContainerLowest),
          'atrasado/card': (status.atrasado, s.surfaceContainerLowest),
          'selo pago': (status.onPagoContainer, status.pagoContainer),
          'selo pendente': (
            status.onPendenteContainer,
            status.pendenteContainer,
          ),
          'selo atrasado': (
            status.onAtrasadoContainer,
            status.atrasadoContainer,
          ),
          'selo encerrada': (
            status.onEncerradaContainer,
            status.encerradaContainer,
          ),
        };
        for (final MapEntry(:key, value: (frente, fundo)) in pares.entries) {
          expect(
            contraste(frente, fundo),
            greaterThanOrEqualTo(4.5),
            reason: key,
          );
        }
      });

      test('bordas de campo e botão com contraste de 3:1 ou mais', () {
        final s = tema.colorScheme;
        expect(
          contraste(s.outline, s.surfaceContainerLowest),
          greaterThanOrEqualTo(3),
        );
        expect(
          contraste(s.outline, s.surfaceContainer),
          greaterThanOrEqualTo(3),
        );
      });
    });
  }

  test('primária do tema claro é o azul da marca', () {
    expect(AppTheme.light.colorScheme.primary, const Color(0xFF1F4FA3));
  });

  group('StatusColors', () {
    test('lerp nos extremos devolve cada tema', () {
      const claro = StatusColors.light;
      const escuro = StatusColors.dark;
      expect(claro.lerp(escuro, 0).pago, claro.pago);
      expect(
        claro.lerp(escuro, 1).onEncerradaContainer,
        escuro.onEncerradaContainer,
      );
      expect(claro.lerp(null, 0.5), same(claro));
    });

    test('copyWith troca só o que foi pedido', () {
      const cor = Color(0xFF000000);
      final copia = StatusColors.light.copyWith(pago: cor);
      expect(copia.pago, cor);
      expect(copia.pendente, StatusColors.light.pendente);
      expect(
        StatusColors.light.copyWith().atrasado,
        StatusColors.light.atrasado,
      );
    });
  });
}
