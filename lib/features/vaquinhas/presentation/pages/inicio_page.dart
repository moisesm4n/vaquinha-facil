import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vaquinha_facil/app/di.dart';
import 'package:vaquinha_facil/app/rotas.dart';
import 'package:vaquinha_facil/app/theme/app_tokens.dart';
import 'package:vaquinha_facil/features/vaquinhas/domain/entities/vaquinha_resumo.dart';
import 'package:vaquinha_facil/features/vaquinhas/presentation/cubit/inicio_cubit.dart';
import 'package:vaquinha_facil/l10n/gen/app_localizations.dart';
import 'package:vaquinha_facil/shared/estado/carga.dart';
import 'package:vaquinha_facil/shared/ui/barra_acao_inferior.dart';
import 'package:vaquinha_facil/shared/ui/barra_superior.dart';
import 'package:vaquinha_facil/shared/ui/estado_carga.dart';
import 'package:vaquinha_facil/shared/ui/estado_vazio.dart';
import 'package:vaquinha_facil/shared/ui/vaquinha_card.dart';

/// Início: vaquinhas ativas e encerradas (RF-05, RF-11, Design 5.2).
class InicioPage extends StatelessWidget {
  /// Cria a tela.
  const new({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => InicioCubit(getIt())..iniciar(),
      child: const _InicioView(),
    );
  }
}

class _InicioView extends StatefulWidget {
  const new();

  @override
  State<_InicioView> createState() => _InicioViewState();
}

class _InicioViewState extends State<_InicioView> {
  late final AppLifecycleListener _ciclo;

  @override
  void initState() {
    super.initState();
    // O relógio do aparelho pode ter mudado com o app em segundo plano.
    _ciclo = AppLifecycleListener(
      onResume: () => context.read<InicioCubit>().iniciar(),
    );
  }

  @override
  void dispose() {
    _ciclo.dispose();
    super.dispose();
  }

  void _abrir(VaquinhaResumo r) => context.pushNamed(
    Rotas.vaquinhaDetalhe,
    pathParameters: {ParametrosRota.vaquinhaId: r.vaquinha.id},
  );

  @override
  Widget build(BuildContext context) {
    final textos = AppLocalizations.of(context);
    final cubit = context.read<InicioCubit>();
    return BlocBuilder<InicioCubit, InicioState>(
      builder: (context, state) {
        final mostrarBarra = state.carga == Carga.pronto && !state.vazio;
        return TelaBase(
          titulo: textos.inicioTitulo,
          voltar: false,
          acoes: [
            AcaoBarra(
              rotulo: textos.inicioAjustes,
              icone: Icons.settings_rounded,
              onPressed: () => context.pushNamed(Rotas.ajustes),
            ),
          ],
          rodape: mostrarBarra
              ? BarraAcaoInferior(
                  rotulo: textos.inicioNovaVaquinha,
                  icone: Icons.add_rounded,
                  onPressed: () => context.pushNamed(Rotas.vaquinhaNova),
                )
              : null,
          corpo: EstadoCarga(
            carga: state.carga,
            onTentarDeNovo: cubit.iniciar,
            conteudo: (_) {
              if (state.vazio) {
                return EstadoVazio(
                  icone: Icons.savings_rounded,
                  titulo: textos.inicioVazioTitulo,
                  texto: textos.inicioVazioTexto,
                  rotuloAcao: textos.inicioVazioBotao,
                  onAcao: () => context.pushNamed(Rotas.vaquinhaNova),
                );
              }
              return ListView(
                padding: const EdgeInsets.all(AppSpacing.md),
                children: [
                  for (final r in state.ativas) ...[
                    VaquinhaCard(resumo: r, onTap: () => _abrir(r)),
                    const SizedBox(height: AppSpacing.md),
                  ],
                  if (state.encerradas.isNotEmpty)
                    OutlinedButton(
                      onPressed: cubit.alternarEncerradas,
                      child: Text(
                        state.mostrarEncerradas
                            ? textos.esconderEncerradas
                            : textos.mostrarEncerradas(state.encerradas.length),
                        textAlign: TextAlign.center,
                      ),
                    ),
                  if (state.mostrarEncerradas)
                    for (final r in state.encerradas) ...[
                      const SizedBox(height: AppSpacing.md),
                      VaquinhaCard(resumo: r, onTap: () => _abrir(r)),
                    ],
                  // Fora da barra: com duas ações, o título não caberia.
                  const SizedBox(height: AppSpacing.md),
                  OutlinedButton.icon(
                    onPressed: () => context.pushNamed(Rotas.relatorios),
                    icon: const Icon(Icons.summarize_rounded),
                    label: Text(textos.relatorios),
                  ),
                ],
              );
            },
          ),
        );
      },
    );
  }
}
