import 'package:material_ui/material_ui.dart';
import 'package:vaquinha_facil/l10n/gen/app_localizations.dart';
import 'package:vaquinha_facil/shared/ui/pagina_provisoria.dart';

/// Formulário de vaquinha nova ou em edição. Provisória até a fase 3.
class VaquinhaFormPage extends StatelessWidget {
  /// Cria a tela; com [vaquinhaId], edita a vaquinha existente.
  const new({super.key, this.vaquinhaId});

  /// Vaquinha em edição; nulo ao criar.
  final String? vaquinhaId;

  @override
  Widget build(BuildContext context) {
    final textos = AppLocalizations.of(context);
    return PaginaProvisoria(
      titulo: vaquinhaId == null
          ? textos.vaquinhaNovaTitulo
          : textos.vaquinhaEditarTitulo,
      parametros: {if (vaquinhaId != null) 'vaquinhaId': vaquinhaId},
    );
  }
}
