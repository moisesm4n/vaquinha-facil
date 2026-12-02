import 'package:material_ui/material_ui.dart';
import 'package:vaquinha_facil/l10n/gen/app_localizations.dart';
import 'package:vaquinha_facil/shared/ui/pagina_provisoria.dart';

/// Histórico do participante (RF-27). Provisória até a fase 5.
class ParticipanteHistoricoPage extends StatelessWidget {
  /// Cria a tela do [participanteId] na [vaquinhaId].
  const new({
    required this.vaquinhaId,
    required this.participanteId,
    super.key,
  });

  /// Vaquinha do participante.
  final String vaquinhaId;

  /// Participante exibido.
  final String participanteId;

  @override
  Widget build(BuildContext context) {
    return PaginaProvisoria(
      titulo: AppLocalizations.of(context).participanteHistoricoTitulo,
      parametros: {'vaquinhaId': vaquinhaId, 'participanteId': participanteId},
    );
  }
}
