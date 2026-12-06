import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vaquinha_facil/app/di.dart';
import 'package:vaquinha_facil/app/rotas.dart';
import 'package:vaquinha_facil/app/theme/app_tokens.dart';
import 'package:vaquinha_facil/features/configuracoes/domain/entities/tamanho_texto.dart';
import 'package:vaquinha_facil/features/configuracoes/domain/usecases/obter_versao.dart';
import 'package:vaquinha_facil/features/configuracoes/presentation/cubit/ajustes_cubit.dart';
import 'package:vaquinha_facil/features/configuracoes/presentation/cubit/preferencias_cubit.dart';
import 'package:vaquinha_facil/features/configuracoes/presentation/widgets/copia_seguranca_secao.dart';
import 'package:vaquinha_facil/l10n/gen/app_localizations.dart';
import 'package:vaquinha_facil/shared/ui/barra_superior.dart';
import 'package:vaquinha_facil/shared/ui/secao_cabecalho.dart';

/// Ajustes: tamanho do texto, apresentação e cópia (RF-35 a RF-37).
///
/// Design 5.10.
class AjustesPage extends StatelessWidget {
  /// Cria a tela.
  const new({super.key});

  /// Nome, versão e licenças (Design 5.10).
  Future<void> _sobre(BuildContext context) async {
    final textos = AppLocalizations.of(context);
    final versao = (await getIt<ObterVersao>()()).valorOuNulo;
    if (!context.mounted) return;
    showAboutDialog(
      context: context,
      applicationName: textos.appTitulo,
      applicationVersion: versao == null ? null : textos.versaoDoApp(versao),
      children: [Text(textos.sobreDescricao)],
    );
  }

  @override
  Widget build(BuildContext context) {
    final textos = AppLocalizations.of(context);
    return BlocProvider(
      create: (_) => AjustesCubit(getIt(), getIt(), getIt()),
      child: TelaBase(
        titulo: textos.ajustesTitulo,
        corpo: ListView(
          padding: const EdgeInsets.only(bottom: AppSpacing.lg),
          children: [
            const SeletorTamanhoTexto(),
            const Divider(height: AppSpacing.xl),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
              child: OutlinedButton.icon(
                onPressed: () => context.pushNamed(Rotas.boasVindas),
                icon: const Icon(Icons.slideshow_rounded),
                label: Text(textos.verApresentacao),
              ),
            ),
            const Divider(height: AppSpacing.xl),
            const CopiaSegurancaSecao(),
            const Divider(height: AppSpacing.xl),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
              child: OutlinedButton.icon(
                onPressed: () => _sobre(context),
                icon: const Icon(Icons.info_outline_rounded),
                label: Text(textos.sobreOApp),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Normal, Grande ou Muito grande, com a amostra que muda na hora (RF-36).
class SeletorTamanhoTexto extends StatelessWidget {
  /// Cria o seletor; lê e grava no `PreferenciasCubit`.
  const new({super.key});

  @override
  Widget build(BuildContext context) {
    final textos = AppLocalizations.of(context);
    final tema = Theme.of(context);
    final cubit = context.watch<PreferenciasCubit>();
    final rotulos = {
      TamanhoTexto.normal: textos.tamanhoNormal,
      TamanhoTexto.grande: textos.tamanhoGrande,
      TamanhoTexto.muitoGrande: textos.tamanhoMuitoGrande,
    };
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SecaoCabecalho(titulo: textos.tamanhoTexto),
        RadioGroup<TamanhoTexto>(
          groupValue: cubit.state.tamanhoTexto,
          onChanged: (t) {
            if (t != null) cubit.tamanho(t).ignore();
          },
          child: Column(
            children: [
              for (final MapEntry(key: t, value: rotulo) in rotulos.entries)
                RadioListTile<TamanhoTexto>(
                  value: t,
                  title: Text(rotulo, style: tema.textTheme.bodyLarge),
                ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.all(AppSpacing.md),
          child: DecoratedBox(
            decoration: BoxDecoration(
              border: Border.all(
                color: tema.colorScheme.outline,
                width: AppSizes.borda,
              ),
              borderRadius: BorderRadius.circular(AppSpacing.sm),
            ),
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.md),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: AppSpacing.xs,
                children: [
                  Text(
                    textos.assimFicaOTexto,
                    style: tema.textTheme.labelMedium,
                  ),
                  Text(
                    textos.exemploTamanhoTexto,
                    style: tema.textTheme.bodyLarge,
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}
