import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vaquinha_facil/app/theme/app_text_scaler.dart';
import 'package:vaquinha_facil/features/configuracoes/domain/entities/tamanho_texto.dart';

AppTextScaler escala(double sistema, TamanhoTexto tamanho) =>
    AppTextScaler(sistema: TextScaler.linear(sistema), fatorApp: tamanho.fator);

/// Simula a escala não linear do Android 14+: cresce menos em fonte grande.
final class _EscalaNaoLinear extends TextScaler {
  const new();

  @override
  double scale(double fontSize) => fontSize < 24 ? fontSize * 2 : fontSize + 24;

  @override
  @Deprecated('Só para cumprir a interface.')
  double get textScaleFactor => 2;
}

void main() {
  group('AppTextScaler', () {
    test('Normal com o sistema em 100% mantém o tamanho', () {
      expect(escala(1, TamanhoTexto.normal).scale(18), 18);
    });

    test('exemplo do Design 4.2: 18 sp, Muito grande, sistema 200%', () {
      expect(
        escala(2, TamanhoTexto.muitoGrande).scale(18),
        closeTo(46.8, 1e-9),
      );
    });

    test('nunca passa de 2,6 vezes o tamanho base', () {
      expect(
        escala(3, TamanhoTexto.muitoGrande).scale(18),
        closeTo(46.8, 1e-9),
      );
      expect(escala(3, TamanhoTexto.normal).scale(20), closeTo(52, 1e-9));
    });

    test('respeita fonte menor no sistema, sem mínimo', () {
      expect(escala(0.85, TamanhoTexto.normal).scale(20), closeTo(17, 1e-9));
    });

    test('aplica o fator do app antes da escala do sistema', () {
      const scaler = AppTextScaler(sistema: _EscalaNaoLinear(), fatorApp: 1.3);
      // 20 * 1,3 = 26 passa do degrau de 24 sp: 26 + 24 = 50 (abaixo de 52).
      expect(scaler.scale(20), closeTo(50, 1e-9));
    });

    test('igualdade por valor', () {
      expect(escala(1, TamanhoTexto.grande), escala(1, TamanhoTexto.grande));
      expect(
        escala(1, TamanhoTexto.grande).hashCode,
        escala(1, TamanhoTexto.grande).hashCode,
      );
      expect(
        escala(1, TamanhoTexto.grande),
        isNot(escala(1, TamanhoTexto.normal)),
      );
    });
  });
}
