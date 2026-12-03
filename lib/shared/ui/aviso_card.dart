import 'package:material_ui/material_ui.dart';
import 'package:vaquinha_facil/app/theme/app_tokens.dart';
import 'package:vaquinha_facil/app/theme/status_colors.dart';

/// Tom do [AvisoCard].
enum TipoAviso {
  /// Informação neutra, em `primaryContainer`.
  info,

  /// Atenção, em `pendenteContainer` das [StatusColors].
  atencao,

  /// Problema, em `errorContainer`.
  erro,
}

/// Aviso na tela: ícone, texto e botão de texto opcional (Design 4.4).
///
/// Usado para vaquinha encerrada, limite atingido e data bloqueada.
class AvisoCard extends StatelessWidget {
  /// Cria o aviso.
  const new({
    required this.texto,
    super.key,
    this.tipo = TipoAviso.info,
    this.icone,
    this.rotuloAcao,
    this.onAcao,
  }) : assert(
         (rotuloAcao == null) == (onAcao == null),
         'rotuloAcao e onAcao andam juntos',
       );

  /// Mensagem do aviso.
  final String texto;

  /// Tom do aviso.
  final TipoAviso tipo;

  /// Ícone; por padrão, um conforme o [tipo].
  final IconData? icone;

  /// Texto do botão opcional.
  final String? rotuloAcao;

  /// Ação do botão opcional.
  final VoidCallback? onAcao;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final status = context.statusColors;
    final (fundo, frente, iconePadrao) = switch (tipo) {
      TipoAviso.info => (
        scheme.primaryContainer,
        scheme.onPrimaryContainer,
        Icons.info_rounded,
      ),
      TipoAviso.atencao => (
        status.pendenteContainer,
        status.onPendenteContainer,
        Icons.warning_rounded,
      ),
      TipoAviso.erro => (
        scheme.errorContainer,
        scheme.onErrorContainer,
        Icons.error_rounded,
      ),
    };
    return Card(
      color: fundo,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.all(Radius.circular(AppRadius.card)),
      ),
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(icone ?? iconePadrao, color: frente, size: AppSizes.icon),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: Text(
                    texto,
                    style: Theme.of(context).textTheme.bodyLarge
                        ?.copyWith(color: frente),
                  ),
                ),
              ],
            ),
            if (rotuloAcao != null) ...[
              const SizedBox(height: AppSpacing.sm),
              Align(
                alignment: AlignmentDirectional.centerEnd,
                child: TextButton(
                  onPressed: onAcao,
                  style: TextButton.styleFrom(foregroundColor: frente),
                  child: Text(rotuloAcao!),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
