import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vaquinha_facil/app/theme/app_tokens.dart';
import 'package:vaquinha_facil/l10n/gen/app_localizations.dart';

/// Campo de texto com rótulo fixo acima, sem rótulo flutuante (Design 4.4).
///
/// O rótulo flutuante encolheria para 12 sp; aqui ele fica em 18 sp e é
/// também o nome do campo para o TalkBack.
class CampoFormulario extends StatelessWidget {
  /// Cria o campo.
  const new({
    required this.rotulo,
    super.key,
    this.controller,
    this.opcional = false,
    this.ajuda,
    this.erro,
    this.dica,
    this.keyboardType,
    this.textInputAction,
    this.inputFormatters,
    this.onChanged,
    this.focusNode,
    this.maxLines = 1,
    this.prefixo,
  });

  /// Nome do campo, ex.: "Telefone com DDD".
  final String rotulo;

  /// Controlador do texto.
  final TextEditingController? controller;

  /// Acrescenta "(opcional)" ao rótulo.
  final bool opcional;

  /// Texto de ajuda abaixo do campo.
  final String? ajuda;

  /// Frase de correção; quando presente, o campo fica em estado de erro.
  final String? erro;

  /// Exemplo dentro do campo vazio.
  final String? dica;

  /// Teclado do campo.
  final TextInputType? keyboardType;

  /// Ação do botão de confirmar do teclado.
  final TextInputAction? textInputAction;

  /// Máscaras e filtros de entrada.
  final List<TextInputFormatter>? inputFormatters;

  /// Chamado a cada mudança de texto.
  final ValueChanged<String>? onChanged;

  /// Foco do campo, para mover o foco ao primeiro campo inválido.
  final FocusNode? focusNode;

  /// Número máximo de linhas; `null` deixa crescer.
  final int? maxLines;

  /// Texto fixo antes do que a pessoa digita, como "R$ ".
  final String? prefixo;

  @override
  Widget build(BuildContext context) {
    final textos = AppLocalizations.of(context);
    final tema = Theme.of(context);
    final nome = opcional ? textos.campoOpcional(rotulo) : rotulo;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ExcludeSemantics(child: Text(nome, style: tema.textTheme.labelMedium)),
        const SizedBox(height: AppSpacing.sm),
        Semantics(
          label: nome,
          child: TextField(
            controller: controller,
            focusNode: focusNode,
            keyboardType: keyboardType,
            textInputAction: textInputAction,
            inputFormatters: inputFormatters,
            onChanged: onChanged,
            maxLines: maxLines,
            style: tema.textTheme.bodyLarge,
            decoration: InputDecoration(
              hintText: dica,
              prefixText: prefixo,
              helperText: ajuda,
              error: erro == null
                  ? null
                  : MensagemErroCampo(erro!, textos.campoErro(erro!)),
            ),
          ),
        ),
      ],
    );
  }
}

/// Frase de erro abaixo de um campo: ícone, texto e leitura "Erro: …".
class MensagemErroCampo extends StatelessWidget {
  /// Cria a mensagem com o [texto] visível e a [leitura] do TalkBack.
  const new(this.texto, this.leitura, {super.key});

  /// Frase de correção.
  final String texto;

  /// O que o TalkBack lê.
  final String leitura;

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    final cor = tema.colorScheme.error;
    return Semantics(
      label: leitura,
      excludeSemantics: true,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.error_rounded, size: AppSizes.chipIcon, color: cor),
          const SizedBox(width: AppSpacing.xs),
          Expanded(
            child: Text(
              texto,
              style: tema.textTheme.bodySmall?.copyWith(color: cor),
            ),
          ),
        ],
      ),
    );
  }
}
