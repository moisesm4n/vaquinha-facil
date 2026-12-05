import 'package:material_ui/material_ui.dart';
import 'package:vaquinha_facil/app/theme/app_tokens.dart';
import 'package:vaquinha_facil/features/cobranca/presentation/cubit/cobrar_todos_cubit.dart';
import 'package:vaquinha_facil/l10n/gen/app_localizations.dart';

/// Cartão da pessoa da vez em "Cobrar todos" (Design 5.8, 8.3).
///
/// Antes de abrir: "Abrir WhatsApp de {nome}" e "Pular {nome}". Depois de
/// abrir, o principal vira "Próximo: {nome}" e aparece "Abrir de novo".
class CobrancaPassoCard extends StatelessWidget {
  /// Cria o cartão do [item].
  const new({
    required this.item,
    required this.abrindo,
    required this.onAbrir,
    required this.onProximo,
    required this.onPular,
    super.key,
    this.seguinte,
  });

  /// Pessoa da vez.
  final ItemCobranca item;

  /// Nome de quem vem depois; nulo na última pessoa.
  final String? seguinte;

  /// Abrindo o WhatsApp agora.
  final bool abrindo;

  /// Abre (ou abre de novo) a cobrança.
  final VoidCallback onAbrir;

  /// Vai para a próxima pessoa.
  final VoidCallback onProximo;

  /// Pula a pessoa da vez.
  final VoidCallback onPular;

  @override
  Widget build(BuildContext context) {
    final textos = AppLocalizations.of(context);
    final tema = Theme.of(context);
    final p = item.participante;
    final aberta = item.situacao == SituacaoCobranca.aberta;
    final proximo = seguinte;

    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: AppSpacing.sm,
          children: [
            Text(p.nome, style: tema.textTheme.titleMedium),
            Text(p.telefone.formatado, style: tema.textTheme.bodyLarge),
            const SizedBox(height: AppSpacing.xs),
            DecoratedBox(
              decoration: BoxDecoration(
                color: tema.colorScheme.surfaceContainerHighest,
                borderRadius: BorderRadius.circular(AppSpacing.sm),
              ),
              child: Padding(
                padding: const EdgeInsets.all(AppSpacing.md),
                child: Text(item.mensagem, style: tema.textTheme.bodyLarge),
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
            if (!aberta) ...[
              FilledButton.icon(
                onPressed: abrindo ? null : onAbrir,
                icon: const Icon(Icons.chat_rounded),
                label: Text(textos.abrirWhatsAppDe(p.nome)),
              ),
              TextButton(
                onPressed: abrindo ? null : onPular,
                child: Text(textos.pularNome(p.nome)),
              ),
            ] else ...[
              FilledButton.icon(
                onPressed: abrindo ? null : onProximo,
                icon: const Icon(Icons.arrow_forward_rounded),
                label: Text(
                  proximo == null
                      ? textos.terminarCobranca
                      : textos.proximoNome(proximo),
                ),
              ),
              OutlinedButton.icon(
                onPressed: abrindo ? null : onAbrir,
                icon: const Icon(Icons.refresh_rounded),
                label: Text(textos.abrirDeNovo),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
