import 'package:material_ui/material_ui.dart';
import 'package:vaquinha_facil/app/theme/app_tokens.dart';

/// Os botões cabem lado a lado em [largura], com o rótulo em até 2 linhas?
///
/// Mede cada palavra com a escala de texto atual; se uma não couber na parte
/// do seu botão (o `flex` em [proporcoes]), eles empilham (Design 4.4).
bool cabemLadoALado(
  BuildContext context,
  double largura,
  List<String> rotulos, {
  bool comIcone = true,
  List<int>? proporcoes,
}) {
  final estilo = Theme.of(context).textTheme.labelLarge;
  final escala = MediaQuery.textScalerOf(context);
  final pesos = proporcoes ?? [for (final _ in rotulos) 1];
  final soma = pesos.fold(0, (a, b) => a + b);
  final livre = largura - AppSpacing.md * (rotulos.length - 1);
  final extra = 2 * AppSpacing.lg + (comIcone ? AppSizes.icon + 8 : 0);
  for (final (i, rotulo) in rotulos.indexed) {
    final parte = livre * pesos[i] / soma;
    for (final palavra in rotulo.split(' ')) {
      final pintor = TextPainter(
        text: TextSpan(text: palavra, style: estilo),
        textScaler: escala,
        textDirection: TextDirection.ltr,
        maxLines: 1,
      )..layout();
      final cabe = pintor.width + extra <= parte;
      pintor.dispose();
      if (!cabe) return false;
    }
  }
  return true;
}
