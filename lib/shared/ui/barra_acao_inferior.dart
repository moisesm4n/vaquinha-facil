import 'package:material_ui/material_ui.dart';
import 'package:vaquinha_facil/app/theme/app_tokens.dart';

/// Barra fixa no rodapé com a ação principal da tela, em largura total.
///
/// Vai em `Scaffold.bottomNavigationBar`.
class BarraAcaoInferior extends StatelessWidget {
  /// Cria a barra com um botão principal.
  const new({
    required this.rotulo,
    required this.onPressed,
    super.key,
    this.icone,
  });

  /// Texto do botão; quebra em linhas se não couber.
  final String rotulo;

  /// Ícone à esquerda do texto.
  final IconData? icone;

  /// Ação do botão.
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final rotulo = Text(this.rotulo, textAlign: TextAlign.center);
    return Material(
      color: scheme.surfaceContainer,
      elevation: 2,
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.md),
          child: SizedBox(
            width: double.infinity,
            child: icone == null
                ? FilledButton(onPressed: onPressed, child: rotulo)
                : FilledButton.icon(
                    onPressed: onPressed,
                    icon: Icon(icone),
                    label: rotulo,
                  ),
          ),
        ),
      ),
    );
  }
}
