import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vaquinha_facil/app/theme/app_tokens.dart';
import 'package:vaquinha_facil/core/errors/result.dart';
import 'package:vaquinha_facil/features/configuracoes/domain/usecases/backup.dart';
import 'package:vaquinha_facil/features/configuracoes/presentation/cubit/ajustes_cubit.dart';
import 'package:vaquinha_facil/l10n/gen/app_localizations.dart';
import 'package:vaquinha_facil/shared/ui/confirmacao_dialog.dart';
import 'package:vaquinha_facil/shared/ui/falhas.dart';
import 'package:vaquinha_facil/shared/ui/secao_cabecalho.dart';

/// "Salvar cópia" e "Restaurar cópia" em Ajustes (RF-35, Design 5.10).
class CopiaSegurancaSecao extends StatelessWidget {
  /// Cria a seção; o `AjustesCubit` vem do contexto.
  const new({super.key});

  Future<void> _salvar(BuildContext context) async {
    final textos = AppLocalizations.of(context);
    final r = await context.read<AjustesCubit>().exportar();
    if (!context.mounted) return;
    switch (r) {
      case Sucesso(valor: final nome?):
        mostrarAviso(context, textos.copiaSalva(nome));
      case Falha(:final failure):
        await mostrarFalha(context, failure);
      case Sucesso() || null:
        break;
    }
  }

  Future<void> _restaurar(BuildContext context) async {
    final cubit = context.read<AjustesCubit>();
    final escolhida = await cubit.escolher();
    if (!context.mounted) return;
    if (escolhida case Falha(:final failure)) {
      return await mostrarFalha(context, failure);
    }
    if (escolhida case Sucesso(valor: final copia?)) {
      return await _confirmarERestaurar(context, cubit, copia);
    }
  }

  Future<void> _confirmarERestaurar(
    BuildContext context,
    AjustesCubit cubit,
    CopiaEscolhida copia,
  ) async {
    final textos = AppLocalizations.of(context);
    final resumo = copia.resumo;
    final ok = await confirmar(
      context,
      titulo: textos.confirmarRestaurarTitulo(_dataLocal(resumo.exportadaEm)),
      texto: textos.confirmarRestaurarTexto(
        resumo.vaquinhas,
        resumo.participantes,
        resumo.pagamentos,
      ),
      rotuloConfirmar: textos.botaoRestaurar,
      destrutivo: true,
    );
    if (!ok || !context.mounted) return;
    final r = await cubit.restaurar(copia);
    if (!context.mounted) return;
    switch (r) {
      case Sucesso():
        mostrarAviso(context, textos.copiaRestaurada);
      case Falha(:final failure):
        await mostrarFalha(context, failure);
      case null:
        break;
    }
  }

  /// "05/12/2026" no fuso do aparelho.
  static String _dataLocal(DateTime instante) {
    final d = instante.toLocal();
    String dois(int n) => n.toString().padLeft(2, '0');
    return '${dois(d.day)}/${dois(d.month)}/${d.year}';
  }

  @override
  Widget build(BuildContext context) {
    final textos = AppLocalizations.of(context);
    final tema = Theme.of(context);
    final op = context.watch<AjustesCubit>().state;
    final livre = op == OperacaoCopia.nenhuma;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SecaoCabecalho(titulo: textos.copiaDeSeguranca),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: AppSpacing.md,
            children: [
              Text(textos.copiaExplicacao, style: tema.textTheme.bodyLarge),
              FilledButton.icon(
                onPressed: livre ? () => _salvar(context) : null,
                icon: const Icon(Icons.save_alt_rounded),
                label: Text(textos.salvarCopia),
              ),
              OutlinedButton.icon(
                onPressed: livre ? () => _restaurar(context) : null,
                icon: const Icon(Icons.restore_rounded),
                label: Text(textos.restaurarCopia),
              ),
              if (!livre) const LinearProgressIndicator(),
            ],
          ),
        ),
      ],
    );
  }
}
