import 'package:material_ui/material_ui.dart';
import 'package:vaquinha_facil/app/theme/app_tokens.dart';

/// Título de seção de lista, lido pelo TalkBack como cabeçalho.
///
/// A [acao] opcional (ex.: "Cobrar todos") desce para a linha de baixo
/// quando não cabe ao lado do título.
class SecaoCabecalho extends StatelessWidget {
  /// Cria o cabeçalho.
  const new({required this.titulo, super.key, this.acao});

  /// Texto do cabeçalho, ex.: "Falta pagar (5)".
  final String titulo;

  /// Botão opcional ao lado do título.
  final Widget? acao;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.sm,
      ),
      child: Wrap(
        alignment: WrapAlignment.spaceBetween,
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: AppSpacing.md,
        runSpacing: AppSpacing.sm,
        children: [
          Semantics(
            header: true,
            child: Text(titulo, style: Theme.of(context).textTheme.titleLarge),
          ),
          ?acao,
        ],
      ),
    );
  }
}
