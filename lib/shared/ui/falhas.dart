import 'package:material_ui/material_ui.dart';
import 'package:vaquinha_facil/core/errors/failure.dart';
import 'package:vaquinha_facil/l10n/gen/app_localizations.dart';
import 'package:vaquinha_facil/shared/ui/confirmacao_dialog.dart';

/// Mostra uma falha que não é de campo, como pede o SDD 10.1.
///
/// Regra de negócio vira diálogo com "Entendi"; erro inesperado vira
/// snackbar "Não foi possível salvar". Falhas de campo ficam no formulário.
Future<void> mostrarFalha(BuildContext context, Failure falha) async {
  final textos = AppLocalizations.of(context);
  switch (falha) {
    case LimiteAtingido(:final limite):
      await avisar(context, texto: textos.limiteAtingido(limite));
    case VaquinhaEncerrada():
      await avisar(context, texto: textos.vaquinhaEncerradaParticipante);
    case RecorrenciaBloqueada():
      await avisar(context, texto: textos.recorrenciaBloqueada);
    case BackupInvalido():
      await avisar(context, texto: textos.backupInvalido);
    case NaoEncontrado():
      _snack(context, textos.vaquinhaNaoEncontrada);
    case Validacao() ||
        PagamentoJaExiste() ||
        TelefoneDuplicado() ||
        VaquinhaNaoEncerrada() ||
        ContatosNegado() ||
        ErroInesperado():
      _snack(context, textos.erroSalvar);
  }
}

/// Snackbar simples, trocando a que estiver na tela.
void mostrarAviso(BuildContext context, String mensagem) =>
    _snack(context, mensagem);

void _snack(BuildContext context, String mensagem) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(mensagem)));
}
