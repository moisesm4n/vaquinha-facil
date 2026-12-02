import 'package:material_ui/material_ui.dart';
import 'package:vaquinha_facil/l10n/gen/app_localizations.dart';

/// Botão "Voltar" com seta e texto, no lugar do ícone sozinho (RNF-05).
class BotaoVoltar extends StatelessWidget {
  /// Cria o botão. Sem [onPressed], fecha a tela atual.
  const new({super.key, this.onPressed});

  /// Ação ao tocar; por padrão, `Navigator.maybePop`.
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    return TextButton.icon(
      onPressed: onPressed ?? () => Navigator.of(context).maybePop(),
      icon: const Icon(Icons.arrow_back_rounded),
      label: Text(AppLocalizations.of(context).voltar),
    );
  }
}
