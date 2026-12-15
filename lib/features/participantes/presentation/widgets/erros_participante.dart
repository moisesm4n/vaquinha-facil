import 'package:vaquinha_facil/core/errors/failure.dart';
import 'package:vaquinha_facil/core/phone/phone_number.dart';
import 'package:vaquinha_facil/features/participantes/domain/entities/formulario_participante.dart';
import 'package:vaquinha_facil/l10n/gen/app_localizations.dart';

/// Frase de correção de um erro do formulário de participante (Design 6).
String? mensagemErroParticipante(AppLocalizations textos, ErroCampo? erro) {
  if (erro == null) return null;
  return switch ((erro.campo, erro.codigo)) {
    (_, FormularioParticipante.vazio) => textos.erroNomeVazio,
    (_, FormularioParticipante.curto) => textos.erroNomeCurto,
    (_, FormularioParticipante.longo) => textos.erroNomeLongo,
    (FormularioParticipante.campoTelefone, final c)
        when c == ErroTelefone.incompleto.name =>
      textos.erroTelefoneIncompleto,
    (FormularioParticipante.campoTelefone, _) => textos.erroTelefoneInvalido,
    (_, FormularioParticipante.entradaFutura) => textos.erroEntradaFutura,
    (_, FormularioParticipante.entradaAntesDoInicio) => textos.erroEntradaAntes(
      erro.dataMinima?.ddMmAaaa ?? '',
    ),
    (_, FormularioParticipante.entradaDepoisDaSaida) =>
      textos.erroEntradaDepoisDaSaida(erro.dataMaxima?.ddMmAaaa ?? ''),
    (_, FormularioParticipante.entradaDepoisDePagamento) =>
      textos.erroEntradaDepoisDePagamento(erro.dataMaxima?.ddMmAaaa ?? ''),
    _ => textos.erroSalvar,
  };
}
