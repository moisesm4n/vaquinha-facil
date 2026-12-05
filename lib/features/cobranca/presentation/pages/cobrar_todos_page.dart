import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vaquinha_facil/app/di.dart';
import 'package:vaquinha_facil/app/theme/app_tokens.dart';
import 'package:vaquinha_facil/features/cobranca/presentation/cubit/cobrar_todos_cubit.dart';
import 'package:vaquinha_facil/features/cobranca/presentation/widgets/cobranca_passo_card.dart';
import 'package:vaquinha_facil/l10n/gen/app_localizations.dart';
import 'package:vaquinha_facil/shared/ui/avisos_pagamento.dart';
import 'package:vaquinha_facil/shared/ui/barra_superior.dart';
import 'package:vaquinha_facil/shared/ui/estado_carga.dart';
import 'package:vaquinha_facil/shared/ui/estado_vazio.dart';

/// Cobrança em sequência de quem falta pagar (RF-33, Design 5.8).
class CobrarTodosPage extends StatelessWidget {
  /// Cria a tela da [vaquinhaId] na [semana] dada, ou na atual.
  const new({required this.vaquinhaId, super.key, this.semana});

  /// Vaquinha cobrada.
  final String vaquinhaId;

  /// Número do período (RN-02); nulo = período atual.
  final int? semana;

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => CobrarTodosCubit(
        getIt(),
        getIt(),
        getIt(),
        vaquinhaId: vaquinhaId,
        numero: semana,
      )..carregar().ignore(),
      child: BlocBuilder<CobrarTodosCubit, CobrarTodosState>(
        builder: (context, s) => TelaBase(
          titulo: AppLocalizations.of(context).cobrarTodosTitulo,
          corpo: EstadoCarga(
            carga: s.carga,
            onTentarDeNovo: context.read<CobrarTodosCubit>().carregar,
            conteudo: (_) => _Sequencia(s),
          ),
        ),
      ),
    );
  }
}

class _Sequencia extends StatelessWidget {
  const new(this.s);

  final CobrarTodosState s;

  @override
  Widget build(BuildContext context) {
    final textos = AppLocalizations.of(context);
    final tema = Theme.of(context);
    final cubit = context.read<CobrarTodosCubit>();
    final total = s.itens.length;

    if (total == 0) {
      return EstadoVazio(
        icone: Icons.check_circle_rounded,
        titulo: textos.ninguemParaCobrar,
        texto: '',
        rotuloAcao: textos.voltarParaVaquinha,
        onAcao: context.pop,
      );
    }

    final daVez = s.daVez;
    return ListView(
      padding: const EdgeInsets.all(AppSpacing.md),
      children: [
        if (daVez == null) ...[
          Semantics(
            liveRegion: true,
            child: Text(
              s.abertas == 1
                  ? textos.cobrancaFimUma
                  : textos.cobrancaFim(s.abertas),
              style: tema.textTheme.titleLarge,
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          FilledButton.icon(
            onPressed: context.pop,
            icon: const Icon(Icons.arrow_back_rounded),
            label: Text(textos.voltarParaVaquinha),
          ),
        ] else ...[
          Semantics(
            liveRegion: true,
            child: Text(
              textos.progressoCobranca(s.atual + 1, total),
              style: tema.textTheme.titleMedium,
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          // O texto "2 de 5" já diz o progresso ao TalkBack.
          ExcludeSemantics(
            child: LinearProgressIndicator(
              value: (s.atual + 1) / total,
              minHeight: AppSpacing.sm,
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          CobrancaPassoCard(
            item: daVez,
            seguinte: s.seguinte?.participante.nome,
            abrindo: s.abrindo,
            onAbrir: () => cobrarComAviso(context, cubit.abrir),
            onProximo: cubit.proximo,
            onPular: cubit.pular,
          ),
        ],
        if (s.passaram.isNotEmpty) ...[
          const SizedBox(height: AppSpacing.lg),
          for (final item in s.passaram)
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: Icon(
                item.situacao == SituacaoCobranca.aberta
                    ? Icons.check_rounded
                    : Icons.redo_rounded,
              ),
              title: Text(item.participante.nome),
              trailing: Text(
                item.situacao == SituacaoCobranca.aberta
                    ? textos.cobrancaAberta
                    : textos.cobrancaPulada,
                style: tema.textTheme.bodyLarge,
              ),
            ),
        ],
      ],
    );
  }
}
