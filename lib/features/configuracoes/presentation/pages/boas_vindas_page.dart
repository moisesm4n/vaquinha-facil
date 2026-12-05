import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vaquinha_facil/app/rotas.dart';
import 'package:vaquinha_facil/app/theme/app_tokens.dart';
import 'package:vaquinha_facil/features/configuracoes/presentation/cubit/preferencias_cubit.dart';
import 'package:vaquinha_facil/l10n/gen/app_localizations.dart';
import 'package:vaquinha_facil/shared/ui/barra_acao_inferior.dart';

/// Apresentação de 3 passos na primeira abertura (RF-37, Design 5.1).
///
/// "Pular" e "Começar" marcam como vista. Aberta por Ajustes, volta para lá.
class BoasVindasPage extends StatefulWidget {
  /// Cria a tela.
  const new({super.key});

  @override
  State<BoasVindasPage> createState() => _BoasVindasPageState();
}

class _BoasVindasPageState extends State<BoasVindasPage> {
  final _paginas = PageController();
  var _atual = 0;

  @override
  void dispose() {
    _paginas.dispose();
    super.dispose();
  }

  Future<void> _concluir() async {
    await context.read<PreferenciasCubit>().concluirOnboarding();
    if (!mounted) return;
    if (context.canPop()) {
      context.pop();
    } else {
      context.goNamed(Rotas.inicio);
    }
  }

  Future<void> _proximo(int total) async {
    if (_atual + 1 >= total) return await _concluir();
    // Com "Remover animações" ligado, a troca é imediata (Design 7.2).
    if (MediaQuery.disableAnimationsOf(context)) {
      _paginas.jumpToPage(_atual + 1);
      return;
    }
    await _paginas.nextPage(
      duration: const Duration(milliseconds: 300),
      curve: Curves.easeOut,
    );
  }

  @override
  Widget build(BuildContext context) {
    final textos = AppLocalizations.of(context);
    final tema = Theme.of(context);
    final passos = [
      (
        Icons.fact_check_rounded,
        textos.boasVindasTitulo,
        textos.boasVindasTexto,
      ),
      (
        Icons.touch_app_rounded,
        textos.boasVindasTitulo2,
        textos.boasVindasTexto2,
      ),
      (Icons.chat_rounded, textos.boasVindasTitulo3, textos.boasVindasTexto3),
    ];
    final ultimo = _atual == passos.length - 1;

    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.all(AppSpacing.sm),
              child: Row(
                children: [
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: Semantics(
                      liveRegion: true,
                      child: Text(
                        textos.passoDe(_atual + 1, passos.length),
                        style: tema.textTheme.titleSmall,
                      ),
                    ),
                  ),
                  if (!ultimo)
                    TextButton(onPressed: _concluir, child: Text(textos.pular)),
                ],
              ),
            ),
            Expanded(
              child: PageView(
                controller: _paginas,
                onPageChanged: (i) => setState(() => _atual = i),
                children: [
                  for (final (icone, titulo, texto) in passos)
                    _Passo(icone: icone, titulo: titulo, texto: texto),
                ],
              ),
            ),
            BarraAcaoInferior(
              rotulo: ultimo ? textos.boasVindasComecar : textos.proximo,
              icone: ultimo ? Icons.check_rounded : Icons.arrow_forward_rounded,
              onPressed: () => _proximo(passos.length),
            ),
          ],
        ),
      ),
    );
  }
}

class _Passo extends StatelessWidget {
  const new({required this.icone, required this.titulo, required this.texto});

  final IconData icone;
  final String titulo;
  final String texto;

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    return SingleChildScrollView(
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: Column(
        spacing: AppSpacing.lg,
        children: [
          ExcludeSemantics(
            child: Icon(icone, size: 160, color: tema.colorScheme.primary),
          ),
          Semantics(
            header: true,
            child: Text(
              titulo,
              style: tema.textTheme.headlineSmall,
              textAlign: TextAlign.center,
            ),
          ),
          Text(
            texto,
            style: tema.textTheme.bodyLarge,
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}
