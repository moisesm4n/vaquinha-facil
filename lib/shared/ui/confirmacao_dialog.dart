import 'package:material_ui/material_ui.dart';
import 'package:vaquinha_facil/app/theme/app_tokens.dart';
import 'package:vaquinha_facil/l10n/gen/app_localizations.dart';

/// Diálogo de confirmação com verbo explícito no botão (Design 4.4).
///
/// Botões empilhados em largura total: a ação por cima e "Cancelar"
/// embaixo. O foco inicial fica em "Cancelar", nunca na ação destrutiva.
class ConfirmacaoDialog extends StatelessWidget {
  /// Cria o diálogo.
  const new({
    required this.titulo,
    required this.rotuloConfirmar,
    super.key,
    this.texto,
    this.rotuloCancelar,
    this.destrutivo = false,
  });

  /// Pergunta, ex.: "Remover Maria da vaquinha?".
  final String titulo;

  /// Explicação do que vai acontecer.
  final String? texto;

  /// Verbo da ação, ex.: "Remover". Nunca "OK" ou "Sim".
  final String rotuloConfirmar;

  /// Texto do botão de saída; por padrão, "Cancelar".
  final String? rotuloCancelar;

  /// Pinta a ação de vermelho.
  final bool destrutivo;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final estiloConfirmar = destrutivo
        ? FilledButton.styleFrom(
            backgroundColor: scheme.error,
            foregroundColor: scheme.onError,
          )
        : null;
    return AlertDialog(
      scrollable: true,
      insetPadding: const EdgeInsets.all(AppSpacing.md),
      contentPadding: const EdgeInsets.fromLTRB(
        AppSpacing.lg,
        AppSpacing.md,
        AppSpacing.lg,
        0,
      ),
      title: Text(titulo),
      content: texto == null ? null : Text(texto!),
      actions: [
        Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            FilledButton(
              style: estiloConfirmar,
              onPressed: () => Navigator.of(context).pop(true),
              child: Text(rotuloConfirmar, textAlign: TextAlign.center),
            ),
            const SizedBox(height: AppSpacing.md),
            TextButton(
              autofocus: true,
              onPressed: () => Navigator.of(context).pop(false),
              child: Text(
                rotuloCancelar ?? AppLocalizations.of(context).cancelar,
                textAlign: TextAlign.center,
              ),
            ),
          ],
        ),
      ],
    );
  }
}

/// Abre um [ConfirmacaoDialog] e devolve `true` só se a ação foi escolhida.
///
/// Tocar fora ou usar o Voltar do Android conta como cancelar.
Future<bool> confirmar(
  BuildContext context, {
  required String titulo,
  required String rotuloConfirmar,
  String? texto,
  String? rotuloCancelar,
  bool destrutivo = false,
}) async {
  final resposta = await showDialog<bool>(
    context: context,
    builder: (_) => ConfirmacaoDialog(
      titulo: titulo,
      texto: texto,
      rotuloConfirmar: rotuloConfirmar,
      rotuloCancelar: rotuloCancelar,
      destrutivo: destrutivo,
    ),
  );
  return resposta ?? false;
}

/// Diálogo de aviso com um só botão, "Entendi" (Design 6, regras de negócio).
Future<void> avisar(BuildContext context, {required String texto}) {
  return showDialog<void>(
    context: context,
    builder: (context) => AlertDialog(
      scrollable: true,
      insetPadding: const EdgeInsets.all(AppSpacing.md),
      content: Text(texto),
      actions: [
        SizedBox(
          width: double.infinity,
          child: FilledButton(
            autofocus: true,
            onPressed: () => Navigator.of(context).pop(),
            child: Text(AppLocalizations.of(context).entendi),
          ),
        ),
      ],
    ),
  );
}
