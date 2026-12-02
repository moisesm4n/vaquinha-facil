import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vaquinha_facil/app/rotas.dart';
import 'package:vaquinha_facil/l10n/gen/app_localizations.dart';
import 'package:vaquinha_facil/shared/ui/barra_superior.dart';
import 'package:vaquinha_facil/shared/ui/estado_vazio.dart';

/// Início: lista de vaquinhas (RF-05, RF-11). Por ora, só o estado vazio.
class InicioPage extends StatelessWidget {
  /// Cria a tela.
  const new({super.key});

  @override
  Widget build(BuildContext context) {
    final textos = AppLocalizations.of(context);
    return TelaBase(
      titulo: textos.inicioTitulo,
      voltar: false,
      acoes: [
        TextButton.icon(
          onPressed: () => context.pushNamed(Rotas.ajustes),
          icon: const Icon(Icons.settings_rounded),
          label: Text(textos.inicioAjustes),
        ),
      ],
      corpo: EstadoVazio(
        icone: Icons.savings_rounded,
        titulo: textos.inicioVazioTitulo,
        texto: textos.inicioVazioTexto,
        rotuloAcao: textos.inicioVazioBotao,
        onAcao: () => context.pushNamed(Rotas.vaquinhaNova),
      ),
    );
  }
}
