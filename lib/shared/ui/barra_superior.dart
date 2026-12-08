import 'package:material_ui/material_ui.dart';
import 'package:vaquinha_facil/app/theme/app_tokens.dart';
import 'package:vaquinha_facil/shared/ui/botao_voltar.dart';

/// Barra superior de altura livre, no lugar do `AppBar` (RNF-04).
///
/// Voltar, título e ações ficam na mesma linha quando cabem; com texto
/// grande, quebram em linhas, e o título quebra sem reticências.
class BarraSuperior extends StatelessWidget {
  /// Cria a barra com o [titulo] da tela.
  const new({
    required this.titulo,
    super.key,
    this.voltar = true,
    this.acoes = const [],
  });

  /// Título da tela, lido pelo TalkBack como cabeçalho.
  final String titulo;

  /// Mostra o [BotaoVoltar] antes do título.
  final bool voltar;

  /// Botões com texto depois do título, ex.: "Ajustes".
  final List<Widget> acoes;

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    return Material(
      color: tema.colorScheme.surface,
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.sm),
        child: SizedBox(
          width: double.infinity,
          // Voltar e título andam juntos; as ações ficam num grupo à parte.
          child: Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.xs,
            children: [
              Wrap(
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: AppSpacing.sm,
                runSpacing: AppSpacing.xs,
                children: [
                  if (voltar) const BotaoVoltar(),
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.sm,
                      vertical: AppSpacing.md,
                    ),
                    child: Semantics(
                      header: true,
                      child: Text(titulo, style: tema.textTheme.titleLarge),
                    ),
                  ),
                ],
              ),
              if (acoes.isNotEmpty)
                Wrap(
                  alignment: WrapAlignment.end,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: AppSpacing.sm,
                  runSpacing: AppSpacing.xs,
                  children: acoes,
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Esqueleto das telas: [BarraSuperior], conteúdo e barra inferior opcional.
class TelaBase extends StatelessWidget {
  /// Cria a tela.
  const new({
    required this.titulo,
    required this.corpo,
    super.key,
    this.voltar = true,
    this.acoes = const [],
    this.rodape,
  });

  /// Título da [BarraSuperior].
  final String titulo;

  /// Conteúdo abaixo da barra.
  final Widget corpo;

  /// Mostra o botão Voltar.
  final bool voltar;

  /// Ações da barra superior.
  final List<Widget> acoes;

  /// Barra inferior fixa, como a `BarraAcaoInferior`.
  final Widget? rodape;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      // Sem rodapé, o conteúdo para acima da barra de navegação do Android;
      // com rodapé, é ele que dá esse recuo.
      body: SafeArea(
        bottom: rodape == null,
        child: _BarraQueRola(
          barra: BarraSuperior(titulo: titulo, voltar: voltar, acoes: acoes),
          corpo: corpo,
        ),
      ),
      bottomNavigationBar: rodape,
    );
  }
}

/// Barra que rola com o conteúdo e volta ao rolar para cima (RNF-04).
///
/// Presa no topo, com fonte grande em tela estreita, não sobraria altura.
/// Flutua só se couber em metade da altura; senão, rola sem voltar.
class _BarraQueRola extends StatefulWidget {
  const new({required this.barra, required this.corpo});

  final Widget barra;
  final Widget corpo;

  @override
  State<_BarraQueRola> createState() => _BarraQueRolaState();
}

class _BarraQueRolaState extends State<_BarraQueRola> {
  final GlobalKey _chave = GlobalKey();
  bool _flutua = false;

  void _medir(double alturaDisponivel) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final altura = _chave.currentContext?.size?.height;
      if (!mounted || altura == null) return;
      final cabe = altura <= alturaDisponivel / 2;
      if (cabe != _flutua) setState(() => _flutua = cabe);
    });
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, limites) {
        _medir(limites.maxHeight);
        final barra = KeyedSubtree(key: _chave, child: widget.barra);
        return NestedScrollView(
          floatHeaderSlivers: _flutua,
          headerSliverBuilder: (_, _) => [
            if (_flutua)
              SliverFloatingHeader(child: barra)
            else
              SliverToBoxAdapter(child: barra),
          ],
          body: widget.corpo,
        );
      },
    );
  }
}
