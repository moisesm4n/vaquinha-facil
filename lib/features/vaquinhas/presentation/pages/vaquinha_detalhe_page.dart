import 'package:material_ui/material_ui.dart';
import 'package:vaquinha_facil/l10n/gen/app_localizations.dart';
import 'package:vaquinha_facil/shared/ui/pagina_provisoria.dart';

/// Relatório da semana de uma vaquinha. Provisória até a fase 3.
class VaquinhaDetalhePage extends StatelessWidget {
  /// Cria a tela da [vaquinhaId] na [semana] dada, ou na atual.
  const new({required this.vaquinhaId, super.key, this.semana});

  /// Vaquinha exibida.
  final String vaquinhaId;

  /// Número do período (RN-02); nulo = período atual.
  final int? semana;

  @override
  Widget build(BuildContext context) {
    return PaginaProvisoria(
      titulo: AppLocalizations.of(context).vaquinhaDetalheTitulo,
      parametros: {'vaquinhaId': vaquinhaId, 'semana': semana},
    );
  }
}
