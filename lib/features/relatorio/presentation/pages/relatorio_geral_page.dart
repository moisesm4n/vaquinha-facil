import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vaquinha_facil/app/di.dart';
import 'package:vaquinha_facil/app/rotas.dart';
import 'package:vaquinha_facil/app/theme/app_tokens.dart';
import 'package:vaquinha_facil/features/relatorio/domain/entities/relatorio_geral.dart';
import 'package:vaquinha_facil/features/relatorio/presentation/cubit/relatorio_geral_cubit.dart';
import 'package:vaquinha_facil/l10n/gen/app_localizations.dart';
import 'package:vaquinha_facil/shared/estado/carga.dart';
import 'package:vaquinha_facil/shared/ui/barra_superior.dart';
import 'package:vaquinha_facil/shared/ui/estado_carga.dart';
import 'package:vaquinha_facil/shared/ui/estado_vazio.dart';
import 'package:vaquinha_facil/shared/ui/secao_cabecalho.dart';

/// Relatório geral: total arrecadado e quanto cada pessoa pagou (RF-38).
///
/// Design 5.11.
class RelatorioGeralPage extends StatelessWidget {
  /// Cria a tela da [vaquinhaId].
  const new({required this.vaquinhaId, super.key});

  /// Vaquinha exibida.
  final String vaquinhaId;

  @override
  Widget build(BuildContext context) {
    final textos = AppLocalizations.of(context);
    return BlocProvider(
      create: (_) =>
          RelatorioGeralCubit(getIt(), vaquinhaId: vaquinhaId)..iniciar(),
      child: BlocBuilder<RelatorioGeralCubit, RelatorioGeralState>(
        builder: (context, s) {
          final r = s.relatorio;
          return TelaBase(
            titulo: textos.relatorioGeral,
            corpo: EstadoCarga(
              // Com dados na tela, um erro novo não os apaga.
              carga: r != null && s.carga == Carga.erro
                  ? Carga.pronto
                  : s.carga,
              onTentarDeNovo: context.read<RelatorioGeralCubit>().iniciar,
              conteudo: (_) => _Relatorio(r!),
            ),
          );
        },
      ),
    );
  }
}

class _Relatorio extends StatelessWidget {
  const new(this.r);

  final RelatorioGeral r;

  @override
  Widget build(BuildContext context) {
    final textos = AppLocalizations.of(context);
    return ListView(
      padding: const EdgeInsets.only(bottom: AppSpacing.lg),
      children: [
        Padding(
          padding: const EdgeInsets.all(AppSpacing.md),
          child: _Resumo(r),
        ),
        if (r.linhas.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: AppSpacing.xl),
            child: EstadoVazio(
              icone: Icons.group_add_rounded,
              titulo: textos.semParticipantesTitulo,
              texto: textos.semParticipantesTexto,
            ),
          )
        else ...[
          SecaoCabecalho(
            titulo: textos.secaoComContagem(
              textos.relatorioGeralPorPessoa,
              r.linhas.length,
            ),
          ),
          for (final l in r.linhas) _Linha(r, l),
        ],
      ],
    );
  }
}

/// Nome da vaquinha, total arrecadado, quanto falta e semanas até hoje.
class _Resumo extends StatelessWidget {
  const new(this.r);

  final RelatorioGeral r;

  @override
  Widget build(BuildContext context) {
    final textos = AppLocalizations.of(context);
    final tema = Theme.of(context);
    final falta = r.falta;
    final semanas = textos.relatorioGeralSemanas(r.semanas);
    return Semantics(
      container: true,
      child: Card(
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.md),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: AppSpacing.xs,
            children: [
              Text(r.vaquinha.titulo, style: tema.textTheme.titleLarge),
              if (r.mostraValores)
                Text(
                  textos.relatorioGeralArrecadado(r.arrecadado.semSimbolo),
                  style: tema.textTheme.headlineMedium,
                ),
              if (falta != null && falta.positivo)
                Text(
                  textos.falta(falta.semSimbolo),
                  style: tema.textTheme.bodyLarge,
                ),
              // Período único não tem semanas para contar.
              if (r.vaquinha.semanal)
                Text(
                  semanas,
                  style: r.mostraValores
                      ? tema.textTheme.bodyLarge
                      : tema.textTheme.headlineMedium,
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Uma pessoa: total pago, semanas pagas e o que falta; toque abre o Histórico.
class _Linha extends StatelessWidget {
  const new(this.r, this.l);

  final RelatorioGeral r;
  final LinhaRelatorioGeral l;

  List<String> _textos(AppLocalizations textos) {
    final atraso = l.emAtraso;
    final saida = l.participante.saidaEm;
    return [
      if (r.mostraValores) textos.pagouValor(l.totalPago.semSimbolo),
      if (r.mostraValores && l.semValorAnotado > 0)
        textos.pagamentosSemValor(l.semValorAnotado),
      if (r.vaquinha.semanal)
        textos.semanasPagas(l.semanasPagas, l.semanasDevidas)
      // O período único começa na criação: só fica sem dever quem entrou
      // depois do fim (RN-10, com o fim editado para antes da entrada).
      else if (l.semanasDevidas == 0)
        textos.periodoUnicoEntrouDepois
      else if (l.semanasPagas > 0)
        textos.periodoUnicoJaPagou
      // Com valor, pagar menos que o devido deixa o resto em aberto (RN-21).
      else if (r.vaquinha.temValor && l.totalPago.positivo)
        textos.periodoUnicoPagouParte
      else
        textos.periodoUnicoNaoPagou,
      if (atraso != null && atraso.positivo) textos.falta(atraso.semSimbolo),
      if (l.credito case final c? when c.positivo)
        textos.creditoValor(c.formatado),
      if (saida != null) textos.saiuEm(saida.ddMmAaaa),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final textos = AppLocalizations.of(context);
    final tema = Theme.of(context);
    final p = l.participante;
    final detalhes = _textos(textos);
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.md,
        0,
        AppSpacing.md,
        AppSpacing.sm,
      ),
      child: Card(
        margin: EdgeInsets.zero,
        clipBehavior: Clip.antiAlias,
        child: Semantics(
          button: true,
          label: [p.nome, ...detalhes].join('. '),
          excludeSemantics: true,
          child: InkWell(
            onTap: () => context.pushNamed(
              Rotas.participanteHistorico,
              pathParameters: {
                ParametrosRota.vaquinhaId: r.vaquinha.id,
                ParametrosRota.participanteId: p.id,
              },
            ),
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: AppSizes.touch),
              child: Padding(
                padding: const EdgeInsets.all(AppSpacing.md),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        spacing: AppSpacing.xs,
                        children: [
                          Text(p.nome, style: tema.textTheme.titleMedium),
                          for (final t in detalhes)
                            Text(t, style: tema.textTheme.bodyMedium),
                        ],
                      ),
                    ),
                    const Icon(Icons.chevron_right_rounded),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
