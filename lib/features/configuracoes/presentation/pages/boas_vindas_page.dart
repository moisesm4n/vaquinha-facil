import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vaquinha_facil/app/rotas.dart';
import 'package:vaquinha_facil/l10n/gen/app_localizations.dart';
import 'package:vaquinha_facil/shared/ui/barra_acao_inferior.dart';
import 'package:vaquinha_facil/shared/ui/pagina_provisoria.dart';

/// Onboarding (RF-37). Provisória até a fase 5.
class BoasVindasPage extends StatelessWidget {
  /// Cria a tela.
  const new({super.key});

  @override
  Widget build(BuildContext context) {
    final textos = AppLocalizations.of(context);
    return PaginaProvisoria(
      titulo: textos.boasVindasTitulo,
      texto: textos.boasVindasTexto,
      voltar: false,
      rodape: BarraAcaoInferior(
        rotulo: textos.boasVindasComecar,
        onPressed: () => context.goNamed(Rotas.inicio),
      ),
    );
  }
}
