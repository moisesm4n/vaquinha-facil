import 'package:material_ui/material_ui.dart';
import 'package:vaquinha_facil/l10n/gen/app_localizations.dart';
import 'package:vaquinha_facil/shared/ui/pagina_provisoria.dart';

/// Ajustes (RF-35, RF-36). Provisória até a fase 5.
class AjustesPage extends StatelessWidget {
  /// Cria a tela.
  const new({super.key});

  @override
  Widget build(BuildContext context) {
    return PaginaProvisoria(titulo: AppLocalizations.of(context).ajustesTitulo);
  }
}
