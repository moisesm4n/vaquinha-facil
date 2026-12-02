import 'package:material_ui/material_ui.dart';
import 'package:vaquinha_facil/l10n/gen/app_localizations.dart';

/// Quanto tempo a ação "Desfazer" fica disponível (RF-24).
const duracaoDesfazer = Duration(seconds: 10);

/// Mostra a snackbar com "Desfazer", trocando a que estiver na tela.
///
/// Com TalkBack ativo, o Flutter mantém a snackbar até o usuário agir,
/// o que dá mais tempo, não menos (Design 7.1).
ScaffoldFeatureController<SnackBar, SnackBarClosedReason> mostrarSnackDesfazer(
  BuildContext context, {
  required String mensagem,
  required VoidCallback onDesfazer,
}) {
  final mensageiro = ScaffoldMessenger.of(context)..hideCurrentSnackBar();
  return mensageiro.showSnackBar(
    SnackBar(
      content: Text(mensagem),
      duration: duracaoDesfazer,
      persist: false,
      action: SnackBarAction(
        label: AppLocalizations.of(context).desfazer,
        onPressed: onDesfazer,
      ),
    ),
  );
}
