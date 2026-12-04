import 'package:material_ui/material_ui.dart';
import 'package:vaquinha_facil/app/theme/app_tokens.dart';
import 'package:vaquinha_facil/features/relatorio/domain/entities/relatorio_periodo.dart';
import 'package:vaquinha_facil/features/relatorio/domain/entities/situacao_pagamento.dart';
import 'package:vaquinha_facil/l10n/gen/app_localizations.dart';
import 'package:vaquinha_facil/shared/ui/status_chip.dart';

/// Linha de participante no relatório do período (Design 4.4).
///
/// Não usa `ListTile`, que limita a altura. Os botões de pagar e cobrar
/// só aparecem quando há ação para eles (fase 4).
class ParticipanteTile extends StatelessWidget {
  /// Cria a linha da [linha] do relatório.
  const new({
    required this.linha,
    required this.periodoTexto,
    required this.onTapNome,
    super.key,
  });

  /// Pessoa, pagamento e situação.
  final LinhaRelatorio linha;

  /// "semana de dd/mm a dd/mm", lido pelo TalkBack.
  final String periodoTexto;

  /// Abre o histórico da pessoa.
  final VoidCallback onTapNome;

  @override
  Widget build(BuildContext context) {
    final textos = AppLocalizations.of(context);
    final tema = Theme.of(context);
    final p = linha.participante;
    final pagamento = linha.pagamento;
    final situacao = switch (linha.situacao) {
      SituacaoPagamento.pago => textos.seloPago,
      SituacaoPagamento.pendente => textos.seloPendente,
      SituacaoPagamento.atrasado => textos.seloAtrasado,
    };
    final leitura = pagamento == null
        ? textos.linhaParticipanteSemantica(
            p.nome,
            p.telefone.formatado,
            situacao,
            periodoTexto,
          )
        : '${p.nome}, ${textos.pagoEm(pagamento.dataPagamento.ddMmAaaa)}.';
    return Semantics(
      button: true,
      label: leitura,
      excludeSemantics: true,
      child: InkWell(
        onTap: onTapNome,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: AppSizes.touch),
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.md),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: AppSpacing.xs,
              children: [
                Text(p.nome, style: tema.textTheme.titleMedium),
                if (pagamento == null)
                  Text(p.telefone.formatado, style: tema.textTheme.bodyMedium)
                else
                  Text(
                    textos.pagoEm(pagamento.dataPagamento.ddMmAaaa),
                    style: tema.textTheme.bodyMedium,
                  ),
                StatusChip(linha.situacao),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
