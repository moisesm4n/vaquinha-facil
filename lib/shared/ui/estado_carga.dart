import 'package:material_ui/material_ui.dart';
import 'package:vaquinha_facil/l10n/gen/app_localizations.dart';
import 'package:vaquinha_facil/shared/estado/carga.dart';
import 'package:vaquinha_facil/shared/ui/estado_vazio.dart';

/// Corpo das telas enquanto carregam, falham ou o registro sumiu.
///
/// Com [Carga.pronto], mostra o [conteudo].
class EstadoCarga extends StatelessWidget {
  /// Cria o corpo.
  const new({
    required this.carga,
    required this.conteudo,
    required this.onTentarDeNovo,
    super.key,
  });

  /// Situação da carga.
  final Carga carga;

  /// Conteúdo pronto.
  final WidgetBuilder conteudo;

  /// Ação de "Tentar de novo".
  final VoidCallback onTentarDeNovo;

  @override
  Widget build(BuildContext context) {
    final textos = AppLocalizations.of(context);
    return switch (carga) {
      Carga.carregando => const Center(child: CircularProgressIndicator()),
      Carga.pronto => conteudo(context),
      Carga.erro => EstadoVazio(
        icone: Icons.error_outline_rounded,
        titulo: textos.erroCarregar,
        texto: '',
        rotuloAcao: textos.tentarDeNovo,
        onAcao: onTentarDeNovo,
      ),
      Carga.naoEncontrado => EstadoVazio(
        icone: Icons.search_off_rounded,
        titulo: textos.vaquinhaNaoEncontrada,
        texto: '',
      ),
    };
  }
}
