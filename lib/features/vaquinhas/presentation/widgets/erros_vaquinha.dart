import 'package:vaquinha_facil/core/errors/failure.dart';
import 'package:vaquinha_facil/features/vaquinhas/domain/entities/formulario_vaquinha.dart';
import 'package:vaquinha_facil/features/vaquinhas/presentation/cubit/vaquinha_form_cubit.dart';
import 'package:vaquinha_facil/l10n/gen/app_localizations.dart';

/// Frase de correção de um erro do formulário de vaquinha (Design 6).
String? mensagemErroVaquinha(AppLocalizations textos, ErroCampo? erro) {
  if (erro == null) return null;
  final data = erro.dataMinima?.ddMmAaaa ?? '';
  return switch (erro.codigo) {
    FormularioVaquinha.vazio => textos.erroTituloVazio,
    FormularioVaquinha.curto => textos.erroTituloCurto,
    FormularioVaquinha.longo => textos.erroTituloLongo,
    FormularioVaquinha.fimAntesDoInicio => textos.erroFimAntesDoInicio,
    FormularioVaquinha.fimNoPassado => textos.erroFimNoPassado(data),
    FormularioVaquinha.fimAntesDeSemanaPaga => textos.erroFimAntesSemanaPaga(
      data,
    ),
    FormularioVaquinha.fimObrigatorioAoReabrir => textos.erroFimObrigatorio,
    FormularioVaquinha.foraDaFaixa => textos.erroLimiteFaixa,
    FormularioVaquinha.limiteAbaixoDosAtivos => textos.erroLimiteAbaixo(
      erro.numero ?? 0,
    ),
    FormularioVaquinha.naoPositivo => textos.erroValorZero,
    FormularioVaquinha.valorObrigatorio => textos.erroTirarValor,
    FormularioVaquinha.valorSemSemana => textos.erroValorSemSemana,
    FormularioVaquinha.chavePixInvalida => textos.erroChavePix,
    VaquinhaFormState.naoNumero => textos.erroNumeroInvalido,
    VaquinhaFormState.valorInvalido => textos.erroValorInvalido,
    _ => textos.erroSalvar,
  };
}
