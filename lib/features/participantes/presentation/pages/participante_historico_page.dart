import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vaquinha_facil/app/di.dart';
import 'package:vaquinha_facil/app/rotas.dart';
import 'package:vaquinha_facil/app/theme/app_tokens.dart';
import 'package:vaquinha_facil/features/participantes/presentation/cubit/historico_cubit.dart';
import 'package:vaquinha_facil/features/relatorio/domain/entities/historico_participante.dart';
import 'package:vaquinha_facil/l10n/gen/app_localizations.dart';
import 'package:vaquinha_facil/shared/ui/aviso_card.dart';
import 'package:vaquinha_facil/shared/ui/barra_superior.dart';
import 'package:vaquinha_facil/shared/ui/estado_carga.dart';
import 'package:vaquinha_facil/shared/ui/estado_vazio.dart';
import 'package:vaquinha_facil/shared/ui/status_chip.dart';
import 'package:vaquinha_facil/shared/ui/textos_periodo.dart';

/// Histórico do participante (RF-27, Design 5.7).
///
/// Por ora só leitura e "Editar"; marcar e cobrar entram na fase 4.
class ParticipanteHistoricoPage extends StatelessWidget {
  /// Cria a tela do [participanteId] na [vaquinhaId].
  const new({
    required this.vaquinhaId,
    required this.participanteId,
    super.key,
  });

  /// Vaquinha do participante.
  final String vaquinhaId;

  /// Participante exibido.
  final String participanteId;

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) =>
          HistoricoCubit(getIt(), participanteId: participanteId)
            ..carregar().ignore(),
      child: BlocBuilder<HistoricoCubit, HistoricoState>(
        builder: (context, s) {
          final textos = AppLocalizations.of(context);
          final cubit = context.read<HistoricoCubit>();
          final h = s.historico;
          return TelaBase(
            titulo: h?.participante.nome ?? textos.participanteHistoricoTitulo,
            acoes: [
              if (h != null)
                TextButton.icon(
                  onPressed: () async {
                    await context.pushNamed(
                      Rotas.participanteEditar,
                      pathParameters: {
                        ParametrosRota.vaquinhaId: vaquinhaId,
                        ParametrosRota.participanteId: participanteId,
                      },
                    );
                    await cubit.carregar();
                  },
                  icon: const Icon(Icons.edit_rounded),
                  label: Text(textos.editar),
                ),
            ],
            corpo: EstadoCarga(
              carga: s.carga,
              onTentarDeNovo: cubit.carregar,
              conteudo: (_) => _Historico(h!),
            ),
          );
        },
      ),
    );
  }
}

class _Historico extends StatelessWidget {
  const new(this.h);

  final HistoricoParticipante h;

  @override
  Widget build(BuildContext context) {
    final textos = AppLocalizations.of(context);
    final tema = Theme.of(context);
    final p = h.participante;
    final saida = p.saidaEm;
    return ListView(
      padding: const EdgeInsets.all(AppSpacing.md),
      children: [
        if (saida != null) ...[
          AvisoCard(
            texto: textos.avisoParticipanteRemovido(saida.ddMmAaaa),
            tipo: TipoAviso.atencao,
          ),
          const SizedBox(height: AppSpacing.md),
        ],
        Text(p.telefone.formatado, style: tema.textTheme.bodyLarge),
        Text(
          textos.participaDesde(p.entradaEm.ddMmAaaa),
          style: tema.textTheme.bodyLarge,
        ),
        if (saida != null)
          Text(textos.saiuEm(saida.ddMmAaaa), style: tema.textTheme.bodyLarge),
        const SizedBox(height: AppSpacing.lg),
        if (h.periodos.isEmpty)
          EstadoVazio(
            icone: Icons.event_rounded,
            titulo: textos.historicoVazio,
            texto: '',
          ),
        for (final item in h.periodos)
          Card(
            margin: const EdgeInsets.only(bottom: AppSpacing.md),
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.md),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: AppSpacing.xs,
                children: [
                  Text(
                    textoDoPeriodo(textos, h.vaquinha, item.periodo),
                    style: tema.textTheme.titleMedium,
                  ),
                  StatusChip(item.situacao),
                  if (item.pagamento case final g?)
                    Text(
                      textos.pagoEm(g.dataPagamento.ddMmAaaa),
                      style: tema.textTheme.bodyMedium,
                    ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}
