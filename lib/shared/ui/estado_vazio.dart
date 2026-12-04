import 'package:material_ui/material_ui.dart';
import 'package:vaquinha_facil/app/theme/app_tokens.dart';

/// Tela sem conteúdo: ícone, título, frase com o próximo passo e um botão.
class EstadoVazio extends StatelessWidget {
  /// Cria o estado vazio.
  const new({
    required this.icone,
    required this.titulo,
    required this.texto,
    super.key,
    this.rotuloAcao,
    this.onAcao,
  }) : assert(
         (rotuloAcao == null) == (onAcao == null),
         'rotuloAcao e onAcao andam juntos',
       );

  /// Ícone de 48 dp no topo.
  final IconData icone;

  /// Título de 26 sp.
  final String titulo;

  /// Frase que diz o próximo passo; vazia, não aparece.
  final String texto;

  /// Texto do botão principal.
  final String? rotuloAcao;

  /// Ação do botão principal.
  final VoidCallback? onAcao;

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              icone,
              size: AppSizes.emptyIcon,
              color: tema.colorScheme.primary,
            ),
            const SizedBox(height: AppSpacing.md),
            Semantics(
              header: true,
              child: Text(
                titulo,
                style: tema.textTheme.headlineSmall,
                textAlign: TextAlign.center,
              ),
            ),
            if (texto.isNotEmpty) ...[
              const SizedBox(height: AppSpacing.sm),
              Text(
                texto,
                style: tema.textTheme.bodyLarge,
                textAlign: TextAlign.center,
              ),
            ],
            if (rotuloAcao != null) ...[
              const SizedBox(height: AppSpacing.lg),
              FilledButton(
                onPressed: onAcao,
                child: Text(rotuloAcao!, textAlign: TextAlign.center),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
