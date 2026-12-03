import 'package:material_ui/material_ui.dart';
import 'package:vaquinha_facil/l10n/gen/app_localizations.dart';
import 'package:vaquinha_facil/shared/ui/pagina_provisoria.dart';

/// Formulário de participante novo ou em edição. Provisória até a fase 3.
class ParticipanteFormPage extends StatelessWidget {
  /// Cria a tela; com [participanteId], edita o participante existente.
  const new({required this.vaquinhaId, super.key, this.participanteId});

  /// Vaquinha do participante.
  final String vaquinhaId;

  /// Participante em edição; nulo ao adicionar.
  final String? participanteId;

  @override
  Widget build(BuildContext context) {
    final textos = AppLocalizations.of(context);
    return PaginaProvisoria(
      titulo: participanteId == null
          ? textos.participanteNovoTitulo
          : textos.participanteEditarTitulo,
      parametros: {
        'vaquinhaId': vaquinhaId,
        if (participanteId != null) 'participanteId': participanteId,
      },
    );
  }
}
