import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vaquinha_facil/app/di.dart';
import 'package:vaquinha_facil/app/theme/app_tokens.dart';
import 'package:vaquinha_facil/features/pagamentos/domain/entities/pagamento.dart';
import 'package:vaquinha_facil/features/pagamentos/domain/usecases/observar_contribuicoes.dart';
import 'package:vaquinha_facil/features/participantes/presentation/cubit/contribuicoes_cubit.dart';
import 'package:vaquinha_facil/l10n/gen/app_localizations.dart';
import 'package:vaquinha_facil/shared/estado/carga.dart';
import 'package:vaquinha_facil/shared/ui/avisos_pagamento.dart';

/// "Contribuições" de Editar participante, só com valor na vaquinha.
///
/// Lista o que a pessoa pagou, com o saldo, e deixa adicionar ou corrigir
/// cada pagamento à mão (RF-25, RN-21).
class SecaoContribuicoes extends StatelessWidget {
  /// Cria a seção da pessoa [participanteId].
  const new({
    required this.vaquinhaId,
    required this.participanteId,
    required this.abrirPagamento,
    super.key,
  });

  /// Vaquinha da pessoa.
  final String vaquinhaId;

  /// Pessoa em edição.
  final String participanteId;

  /// Abre a folha de pagamento.
  final AbrirPagamento abrirPagamento;

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => ContribuicoesCubit(
        getIt(),
        getIt(),
        vaquinhaId: vaquinhaId,
        participanteId: participanteId,
      ),
      child: BlocBuilder<ContribuicoesCubit, ContribuicoesState>(
        builder: (context, s) => switch (s) {
          ContribuicoesState(carga: Carga.pronto, :final contribuicoes?) =>
            _Lista(contribuicoes, participanteId, abrirPagamento),
          _ => const SizedBox.shrink(),
        },
      ),
    );
  }
}

class _Lista extends StatelessWidget {
  const new(this.c, this.participanteId, this.abrirPagamento);

  final Contribuicoes c;
  final String participanteId;
  final AbrirPagamento abrirPagamento;

  @override
  Widget build(BuildContext context) {
    final textos = AppLocalizations.of(context);
    final tema = Theme.of(context);
    final cubit = context.read<ContribuicoesCubit>();

    Future<void> abrir({String? pagamentoId}) async {
      final r = await abrirPagamento(
        context,
        participanteId: participanteId,
        pagamentoId: pagamentoId,
      );
      if (r != null && context.mounted) {
        avisarPagamento(context, r, desfazer: cubit.desfazer);
      }
    }

    final situacao = c.emAberto.positivo
        ? textos.emAbertoValor(c.emAberto.formatado)
        : c.credito.positivo
        ? textos.creditoValor(c.credito.formatado)
        : textos.emDia;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: AppSpacing.xl),
        Semantics(
          header: true,
          child: Text(textos.contribuicoes, style: tema.textTheme.titleMedium),
        ),
        const SizedBox(height: AppSpacing.sm),
        Text(
          '${textos.pagouAteAgora(c.pago.formatado)}. $situacao.',
          style: tema.textTheme.bodyLarge,
        ),
        const SizedBox(height: AppSpacing.sm),
        if (c.pagamentos.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
            child: Text(
              textos.nenhumaContribuicao,
              style: tema.textTheme.bodyMedium,
            ),
          ),
        for (final g in c.pagamentos)
          _Item(g, onTap: () => abrir(pagamentoId: g.id)),
        const SizedBox(height: AppSpacing.sm),
        OutlinedButton.icon(
          onPressed: abrir,
          icon: const Icon(Icons.add_rounded),
          label: Text(textos.adicionarContribuicao),
        ),
      ],
    );
  }
}

/// Data, valor e forma; o toque abre o pagamento para corrigir.
class _Item extends StatelessWidget {
  const new(this.g, {required this.onTap});

  final Pagamento g;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final textos = AppLocalizations.of(context);
    final tema = Theme.of(context);
    final forma = switch (g.forma) {
      FormaPagamento.pix => textos.formaPix,
      FormaPagamento.dinheiro => textos.formaDinheiro,
      FormaPagamento.outro => textos.formaOutro,
      null => null,
    };
    // Marcado antes de a vaquinha ter valor: vale o da semana (RN-20).
    final valor = g.valor?.formatado ?? textos.valorDaSemana;
    final linha = [valor, ?forma].join(' · ');
    return Semantics(
      button: true,
      label: textos.contribuicaoSemantica(g.dataPagamento.ddMmAaaa, linha),
      excludeSemantics: true,
      child: InkWell(
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: AppSizes.touch),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        g.dataPagamento.ddMmAaaa,
                        style: tema.textTheme.titleSmall,
                      ),
                      Text(linha, style: tema.textTheme.bodyMedium),
                    ],
                  ),
                ),
                const Icon(Icons.chevron_right_rounded),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
