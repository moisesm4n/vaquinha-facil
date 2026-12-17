import 'package:vaquinha_facil/core/calendar/calendar_date.dart';
import 'package:vaquinha_facil/core/errors/failure.dart';
import 'package:vaquinha_facil/core/money/money.dart';
import 'package:vaquinha_facil/features/vaquinhas/domain/entities/chave_pix.dart';
import 'package:vaquinha_facil/features/vaquinhas/domain/entities/valor_vaquinha.dart';
import 'package:vaquinha_facil/features/vaquinhas/domain/entities/vaquinha.dart';

/// Campos do formulário de vaquinha, já convertidos pela tela (RF-01 a RF-07).
final class FormularioVaquinha {
  /// Cria o formulário.
  const new({
    required this.titulo,
    this.dataRecorrencia,
    this.dataFinalizacao,
    this.limiteParticipantes,
    this.valor,
    this.modoValor = ModoValor.porPessoa,
    this.chavePix,
    this.diasPorSemana = 7,
  });

  /// Campo do título.
  static const campoTitulo = 'titulo';

  /// Campo da data de recorrência.
  static const campoRecorrencia = 'dataRecorrencia';

  /// Campo da data de fim.
  static const campoFinalizacao = 'dataFinalizacao';

  /// Campo do limite de participantes.
  static const campoLimite = 'limiteParticipantes';

  /// Campo do valor.
  static const campoValor = 'valor';

  /// Campo da chave Pix.
  static const campoPix = 'chavePix';

  /// Campo dos dias de cada semana.
  static const campoDias = 'diasPorSemana';

  /// Chave Pix que não é CPF, CNPJ, celular, e-mail nem chave aleatória.
  static const chavePixInvalida = 'chavePixInvalida';

  /// Título vazio.
  static const vazio = 'vazio';

  /// Texto mais curto que o mínimo.
  static const curto = 'curto';

  /// Texto mais longo que o máximo.
  static const longo = 'longo';

  /// Número fora da faixa permitida.
  static const foraDaFaixa = 'foraDaFaixa';

  /// Valor zero.
  static const naoPositivo = 'naoPositivo';

  /// Data de fim antes do início ou da criação (RF-02).
  static const fimAntesDoInicio = 'fimAntesDoInicio';

  /// Data de fim antes de hoje.
  static const fimNoPassado = 'fimNoPassado';

  /// Data de fim antes da última semana com pagamento (RN-19).
  static const fimAntesDeSemanaPaga = 'fimAntesDeSemanaPaga';

  /// Limite menor que os participantes ativos (RN-06).
  static const limiteAbaixoDosAtivos = 'limiteAbaixoDosAtivos';

  /// Valor apagado numa vaquinha que já tem pagamentos (RN-20).
  static const valorObrigatorio = 'valorObrigatorio';

  /// Valor novo sem semana em que valer: a última já começou (RN-20).
  static const valorSemSemana = 'valorSemSemana';

  /// Data de fim obrigatória ao reabrir com o fim já passado (RN-14).
  static const fimObrigatorioAoReabrir = 'fimObrigatorioAoReabrir';

  /// Título digitado.
  final String titulo;

  /// Início da primeira semana.
  final CalendarDate? dataRecorrencia;

  /// Último dia.
  final CalendarDate? dataFinalizacao;

  /// Limite de participantes.
  final int? limiteParticipantes;

  /// Valor por pessoa ou total a dividir, conforme [modoValor] (RF-06).
  final Money? valor;

  /// Como o [valor] é cobrado.
  final ModoValor modoValor;

  /// Chave Pix.
  final String? chavePix;

  /// Dias de cada semana: 5 ou 7 (RN-02).
  final int diasPorSemana;

  /// Dias que vão para a vaquinha; sem recorrência, a semana não existe.
  int get diasGravados => dataRecorrencia == null ? 7 : diasPorSemana;

  /// Título sem espaços nas pontas.
  String get tituloLimpo => titulo.trim();

  /// Chave Pix no formato do seu tipo (ex.: CPF com pontuação); vazia vira
  /// `null`.
  String? get chavePixLimpa {
    final c = chavePix?.trim();
    return c == null || c.isEmpty ? null : ChavePix.normalizar(c);
  }

  /// Erros dos campos que não dependem do que está gravado.
  ///
  /// [inicio] é o dia da criação. Com [fimMinimo], o fim não pode ficar
  /// antes dele: a criação passa hoje (SDD 5.4); a edição usa só o RN-19.
  List<ErroCampo> validarCampos({
    required CalendarDate inicio,
    CalendarDate? fimMinimo,
  }) {
    final erros = <ErroCampo>[];
    final t = tituloLimpo;
    if (t.isEmpty) {
      erros.add(const ErroCampo(campoTitulo, vazio));
    } else if (t.length < 3) {
      erros.add(const ErroCampo(campoTitulo, curto));
    } else if (t.length > 60) {
      erros.add(const ErroCampo(campoTitulo, longo));
    }
    final fim = dataFinalizacao;
    if (fim != null) {
      final recorrencia = dataRecorrencia;
      final minimo = recorrencia == null
          ? inicio
          : maiorData(inicio, recorrencia);
      if (fim.isBefore(minimo)) {
        erros.add(
          ErroCampo(campoFinalizacao, fimAntesDoInicio, dataMinima: minimo),
        );
      } else if (fimMinimo != null && fim.isBefore(fimMinimo)) {
        erros.add(
          ErroCampo(campoFinalizacao, fimNoPassado, dataMinima: fimMinimo),
        );
      }
    }
    final limite = limiteParticipantes;
    if (limite != null && (limite < 1 || limite > 500)) {
      erros.add(const ErroCampo(campoLimite, foraDaFaixa));
    }
    final valor = this.valor;
    if (valor != null && !valor.positivo) {
      erros.add(const ErroCampo(campoValor, naoPositivo));
    }
    final pix = chavePixLimpa;
    if (pix != null && ChavePix.tipo(pix) == null) {
      erros.add(const ErroCampo(campoPix, chavePixInvalida));
    }
    if (!Vaquinha.diasPermitidos.contains(diasPorSemana)) {
      erros.add(const ErroCampo(campoDias, foraDaFaixa));
    }
    return erros;
  }
}
