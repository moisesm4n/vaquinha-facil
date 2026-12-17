import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vaquinha_facil/app/di.dart';
import 'package:vaquinha_facil/app/rotas.dart';
import 'package:vaquinha_facil/app/theme/app_tokens.dart';
import 'package:vaquinha_facil/features/relatorio/presentation/cubit/relatorios_cubit.dart';
import 'package:vaquinha_facil/features/vaquinhas/domain/entities/vaquinha_resumo.dart';
import 'package:vaquinha_facil/l10n/gen/app_localizations.dart';
import 'package:vaquinha_facil/shared/ui/barra_superior.dart';
import 'package:vaquinha_facil/shared/ui/estado_carga.dart';
import 'package:vaquinha_facil/shared/ui/estado_vazio.dart';
import 'package:vaquinha_facil/shared/ui/secao_cabecalho.dart';
import 'package:vaquinha_facil/shared/ui/vaquinha_card.dart';

/// Relatórios: escolha da vaquinha para o relatório geral (RF-38, Design 5.12).
///
/// A lista é a do Início, com as encerradas sempre à mostra.
class RelatoriosPage extends StatelessWidget {
  /// Cria a tela.
  const new({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => RelatoriosCubit(getIt())..iniciar(),
      child: const _RelatoriosView(),
    );
  }
}

class _RelatoriosView extends StatelessWidget {
  const new();

  @override
  Widget build(BuildContext context) {
    final textos = AppLocalizations.of(context);
    final cubit = context.read<RelatoriosCubit>();
    void abrir(VaquinhaResumo r) => context.pushNamed(
      Rotas.relatorioGeral,
      pathParameters: {ParametrosRota.vaquinhaId: r.vaquinha.id},
    );
    return BlocBuilder<RelatoriosCubit, RelatoriosState>(
      builder: (context, state) => TelaBase(
        titulo: textos.relatorios,
        corpo: EstadoCarga(
          carga: state.carga,
          onTentarDeNovo: cubit.iniciar,
          conteudo: (_) {
            if (state.vazio) {
              return EstadoVazio(
                icone: Icons.summarize_rounded,
                titulo: textos.inicioVazioTitulo,
                texto: textos.inicioVazioTexto,
              );
            }
            return ListView(
              padding: const EdgeInsets.all(AppSpacing.md),
              children: [
                Text(
                  textos.relatoriosEscolha,
                  style: Theme.of(context).textTheme.bodyLarge,
                ),
                if (state.ativas.isNotEmpty) ...[
                  SecaoCabecalho(
                    titulo: textos.secaoComContagem(
                      textos.relatoriosAtivas,
                      state.ativas.length,
                    ),
                  ),
                  for (final r in state.ativas) ...[
                    VaquinhaCard(resumo: r, onTap: () => abrir(r)),
                    const SizedBox(height: AppSpacing.md),
                  ],
                ],
                if (state.encerradas.isNotEmpty) ...[
                  SecaoCabecalho(
                    titulo: textos.secaoComContagem(
                      textos.relatoriosEncerradas,
                      state.encerradas.length,
                    ),
                  ),
                  for (final r in state.encerradas) ...[
                    VaquinhaCard(resumo: r, onTap: () => abrir(r)),
                    const SizedBox(height: AppSpacing.md),
                  ],
                ],
              ],
            );
          },
        ),
      ),
    );
  }
}
