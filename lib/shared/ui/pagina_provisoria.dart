import 'package:material_ui/material_ui.dart';
import 'package:vaquinha_facil/l10n/gen/app_localizations.dart';
import 'package:vaquinha_facil/shared/ui/barra_superior.dart';
import 'package:vaquinha_facil/shared/ui/estado_vazio.dart';

/// Tela provisória das rotas da fase 1; cada fase troca pela tela real.
class PaginaProvisoria extends StatelessWidget {
  /// Cria a tela com [titulo] e os [parametros] recebidos da rota.
  const new({
    required this.titulo,
    super.key,
    this.parametros = const {},
    this.voltar = true,
    this.texto,
    this.rodape,
  });

  /// Título da barra superior.
  final String titulo;

  /// Parâmetros da rota, mostrados para conferir a navegação.
  final Map<String, Object?> parametros;

  /// Mostra o botão Voltar.
  final bool voltar;

  /// Texto da tela; por padrão, o aviso de tela em construção.
  final String? texto;

  /// Barra inferior fixa.
  final Widget? rodape;

  @override
  Widget build(BuildContext context) {
    final detalhes = parametros.entries
        .map((e) => '${e.key}: ${e.value ?? '-'}')
        .join('\n');
    return TelaBase(
      titulo: titulo,
      voltar: voltar,
      rodape: rodape,
      corpo: EstadoVazio(
        icone: Icons.construction_rounded,
        titulo: titulo,
        texto: [
          texto ?? AppLocalizations.of(context).telaEmConstrucao,
          if (detalhes.isNotEmpty) detalhes,
        ].join('\n\n'),
      ),
    );
  }
}
