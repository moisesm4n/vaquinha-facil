import 'package:material_ui/material_ui.dart';
import 'package:vaquinha_facil/app/theme/app_tokens.dart';

/// Dois botões cabem lado a lado em [largura], com o rótulo em até 2 linhas?
///
/// Mede a palavra mais longa de cada rótulo com a escala de texto atual; se
/// ela não couber na metade da largura, os botões empilham (Design 4.4).
bool cabemLadoALado(
  BuildContext context,
  double largura,
  List<String> rotulos, {
  bool comIcone = true,
}) {
  final estilo = Theme.of(context).textTheme.labelLarge;
  final escala = MediaQuery.textScalerOf(context);
  final metade = (largura - AppSpacing.md) / 2;
  final extra = 2 * AppSpacing.lg + (comIcone ? AppSizes.icon + 8 : 0);
  for (final rotulo in rotulos) {
    for (final palavra in rotulo.split(' ')) {
      final pintor = TextPainter(
        text: TextSpan(text: palavra, style: estilo),
        textScaler: escala,
        textDirection: TextDirection.ltr,
        maxLines: 1,
      )..layout();
      final cabe = pintor.width + extra <= metade;
      pintor.dispose();
      if (!cabe) return false;
    }
  }
  return true;
}
