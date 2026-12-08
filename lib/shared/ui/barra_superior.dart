import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:vaquinha_facil/app/theme/app_tokens.dart';
import 'package:vaquinha_facil/l10n/gen/app_localizations.dart';
import 'package:vaquinha_facil/shared/ui/botao_voltar.dart';

/// Ação da [BarraSuperior]: ícone e texto, nunca ícone sozinho (RNF-05).
@immutable
class AcaoBarra {
  /// Cria a ação.
  const new({
    required this.rotulo,
    required this.icone,
    required this.onPressed,
  });

  /// Texto do botão, ex.: "Editar".
  final String rotulo;

  /// Ícone antes do texto.
  final IconData icone;

  /// O que o toque faz.
  final VoidCallback onPressed;
}

/// Barra superior de uma linha só, no lugar do `AppBar` (Design 7.2).
///
/// Voltar à esquerda, título no meio e ações no canto direito. Título longo
/// ganha reticências; o TalkBack lê o nome inteiro. Com fonte grande, os
/// textos da barra crescem só até a linha caber (RNF-04).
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
  final List<AcaoBarra> acoes;

  /// Parte fixa de cada botão: padding dos lados, ícone e espaço até o texto.
  static const double _fixoBotao =
      2 * AppSpacing.md + AppSizes.icon + AppSpacing.sm;

  /// Letras do título que aparecem antes das reticências, se der.
  static const _letrasMinimas = 4;

  static const double _folga = 2;

  /// Maior escala de texto em que Voltar, título e ações cabem na linha.
  ///
  /// Abaixo do tamanho base só em último caso: antes, o título fica com
  /// uma letra e as reticências.
  double _escalaQueCabe(BuildContext context, double largura) {
    final comLetras = _escala(context, largura, _letrasMinimas);
    if (comLetras >= 1) return comLetras;
    return math.max(0, math.min(1, _escala(context, largura, 1)));
  }

  /// Escala com [letras] do título à mostra antes das reticências.
  ///
  /// As larguras dos textos crescem com a escala; o resto é fixo. Por isso
  /// a conta é linear: escala = (largura - fixo) / soma dos textos em 1,0.
  double _escala(BuildContext context, double largura, int letras) {
    final tema = Theme.of(context);
    final estiloBotao =
        tema.textButtonTheme.style?.textStyle?.resolve(const {}) ??
        tema.textTheme.labelLarge;
    double medir(String texto, TextStyle? estilo) {
      final pintor = TextPainter(
        text: TextSpan(text: texto, style: estilo),
        textDirection: TextDirection.ltr,
        maxLines: 1,
      )..layout();
      final largura = pintor.width;
      pintor.dispose();
      return largura;
    }

    final rotulos = [
      if (voltar) AppLocalizations.of(context).voltar,
      for (final a in acoes) a.rotulo,
    ];
    final tituloMinimo = titulo.characters.length <= letras
        ? titulo
        : '${titulo.characters.take(letras)}…';
    final textos =
        medir(tituloMinimo, tema.textTheme.titleLarge) +
        rotulos.fold(0.0, (soma, r) => soma + medir(r, estiloBotao));
    final fixo =
        2 * AppSpacing.sm +
        rotulos.length * _fixoBotao +
        (acoes.isEmpty ? 0 : acoes.length - 1) * AppSpacing.sm;
    // Folga para o arredondamento não tirar a última letra do título.
    return (largura - fixo - _folga) / textos;
  }

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    return Material(
      color: tema.colorScheme.surface,
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.sm),
        child: LayoutBuilder(
          builder: (context, limites) => MediaQuery.withClampedTextScaling(
            minScaleFactor: 0,
            maxScaleFactor: _escalaQueCabe(context, limites.maxWidth),
            child: Row(
              children: [
                if (voltar) const BotaoVoltar(),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.sm,
                      vertical: AppSpacing.md,
                    ),
                    child: Semantics(
                      header: true,
                      child: Text(
                        titulo,
                        style: tema.textTheme.titleLarge,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ),
                ),
                for (final (i, a) in acoes.indexed) ...[
                  if (i > 0) const SizedBox(width: AppSpacing.sm),
                  TextButton.icon(
                    onPressed: a.onPressed,
                    icon: Icon(a.icone),
                    label: Text(a.rotulo, maxLines: 1, softWrap: false),
                  ),
                ],
              ],
            ),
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
  final List<AcaoBarra> acoes;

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
