import 'package:material_ui/material_ui.dart';
import 'package:vaquinha_facil/l10n/gen/app_localizations.dart';
import 'package:vaquinha_facil/shared/ui/pagina_provisoria.dart';

/// Cobrança em sequência (RF-33). Provisória até a fase 5.
class CobrarTodosPage extends StatelessWidget {
  /// Cria a tela da [vaquinhaId] na [semana] dada, ou na atual.
  const new({required this.vaquinhaId, super.key, this.semana});

  /// Vaquinha cobrada.
  final String vaquinhaId;

  /// Número do período (RN-02); nulo = período atual.
  final int? semana;

  @override
  Widget build(BuildContext context) {
    return PaginaProvisoria(
      titulo: AppLocalizations.of(context).cobrarTodosTitulo,
      parametros: {'vaquinhaId': vaquinhaId, 'semana': semana},
    );
  }
}
