import 'package:material_ui/material_ui.dart';
import 'package:vaquinha_facil/l10n/gen/app_localizations.dart';
import 'package:vaquinha_facil/shared/ui/pagina_provisoria.dart';

/// Modelo da mensagem de cobrança (RF-34). Provisória até a fase 5.
class MensagemCobrancaPage extends StatelessWidget {
  /// Cria a tela da [vaquinhaId].
  const new({required this.vaquinhaId, super.key});

  /// Vaquinha dona da mensagem.
  final String vaquinhaId;

  @override
  Widget build(BuildContext context) {
    return PaginaProvisoria(
      titulo: AppLocalizations.of(context).mensagemCobrancaTitulo,
      parametros: {'vaquinhaId': vaquinhaId},
    );
  }
}
