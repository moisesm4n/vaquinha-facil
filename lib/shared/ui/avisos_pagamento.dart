import 'package:material_ui/material_ui.dart';
import 'package:vaquinha_facil/core/errors/failure.dart';
import 'package:vaquinha_facil/core/errors/result.dart';
import 'package:vaquinha_facil/features/cobranca/domain/gateways/cobranca_gateway.dart';
import 'package:vaquinha_facil/features/pagamentos/domain/entities/resultado_pagamento.dart';
import 'package:vaquinha_facil/l10n/gen/app_localizations.dart';
import 'package:vaquinha_facil/shared/ui/falhas.dart';
import 'package:vaquinha_facil/shared/ui/snack_desfazer.dart';

/// Abre a folha de pagamento do participante (SDD 7.1).
///
/// Com [numeroPeriodo], a semana tocada; com [pagamentoId], edita aquele
/// pagamento; sem nenhum, um pagamento novo para o saldo (RN-21).
/// O `app/router.dart` entrega a implementação às telas, porque uma
/// feature não importa a apresentação de outra (SDD 4, regra 4).
typedef AbrirPagamento = Future<ResultadoPagamento?> Function(
  BuildContext context, {
  required String participanteId,
  int? numeroPeriodo,
  String? pagamentoId,
});

/// Snackbar de quando a folha de pagamento fecha (Design 5.5).
///
/// Registro novo ganha "Desfazer" por 10 s, sem confirmação (RF-24, RNF-08);
/// [depoisDeDesfazer] devolve o foco à linha da pessoa (Design 7.2).
void avisarPagamento(
  BuildContext context,
  ResultadoPagamento resultado, {
  required Future<Result<void>> Function(String pagamentoId) desfazer,
  VoidCallback? depoisDeDesfazer,
}) {
  final textos = AppLocalizations.of(context);
  // Guardado antes: a snackbar pode durar mais que a tela.
  final mensageiro = ScaffoldMessenger.of(context);
  void aviso(String texto) => mensageiro
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(texto)));

  switch (resultado) {
    case PagamentoRegistrado(:final nome, :final pagamentoId):
      mostrarSnackDesfazer(
        context,
        mensagem: textos.pagamentoMarcado(nome),
        onDesfazer: () async {
          final r = await desfazer(pagamentoId);
          aviso(switch (r) {
            Sucesso() => textos.pagamentoDesfeito(nome),
            Falha() => textos.erroSalvar,
          });
          if (r is Sucesso) depoisDeDesfazer?.call();
        },
      );
    case PagamentoAlterado():
      aviso(textos.alteracoesSalvas);
    case PagamentoDesfeito(:final nome):
      aviso(textos.pagamentoDesfeito(nome));
  }
}

/// Abre a cobrança e avisa quando ela saiu pelo compartilhamento (RF-32).
///
/// Resultado nulo quer dizer que nada foi aberto, e não há o que avisar.
Future<void> cobrarComAviso(
  BuildContext context,
  Future<Result<CanalCobranca>?> Function() cobrar,
) async {
  final textos = AppLocalizations.of(context);
  final r = await cobrar();
  if (r == null || !context.mounted) return;
  switch (r) {
    case Sucesso(valor: CanalCobranca.whatsapp):
      break;
    case Sucesso(valor: CanalCobranca.compartilhamento):
      mostrarAviso(context, textos.semWhatsApp);
    case Falha(failure: NaoEncontrado() && final f):
      await mostrarFalha(context, f);
    case Falha():
      mostrarAviso(context, textos.erroCobrar);
  }
}
