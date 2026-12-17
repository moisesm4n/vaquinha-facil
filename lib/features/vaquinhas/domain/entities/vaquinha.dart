import 'package:equatable/equatable.dart';
import 'package:vaquinha_facil/core/calendar/calendar_date.dart';
import 'package:vaquinha_facil/features/vaquinhas/domain/entities/valor_vaquinha.dart';

/// Vaquinha: o grupo que contribui, com ou sem cobrança semanal (SDD 5.1).
final class Vaquinha extends Equatable {
  /// Cria a vaquinha.
  const new({
    required this.id,
    required this.titulo,
    required this.dataCriacao,
    required this.criadaEm,
    this.dataRecorrencia,
    this.dataFinalizacao,
    this.limiteParticipantes,
    this.valores = const [],
    this.chavePix,
    this.modeloMensagem,
    this.encerradaEm,
    this.diasPorSemana = 7,
  });

  /// Tamanhos de semana aceitos: dias úteis ou a semana inteira (RN-02).
  static const diasPermitidos = {5, 7};

  /// Identificador (UUID).
  final String id;

  /// Título, de 3 a 60 caracteres (RF-01).
  final String titulo;

  /// Início da primeira semana; nulo = período único (RF-03).
  final CalendarDate? dataRecorrencia;

  /// Último dia da vaquinha (RF-02).
  final CalendarDate? dataFinalizacao;

  /// Máximo de participantes ativos, de 1 a 500 (RF-04).
  final int? limiteParticipantes;

  /// Valores da vaquinha, do primeiro ao último; vazia = sem valor
  /// (RF-06, RN-20). O primeiro sempre vale a partir do período 1.
  final List<ValorVaquinha> valores;

  /// Chave Pix do organizador (RF-07).
  final String? chavePix;

  /// Modelo próprio da mensagem de cobrança; nulo = padrão (RF-34, RN-16).
  final String? modeloMensagem;

  /// Dia local da criação (RN-01, RN-17).
  final CalendarDate dataCriacao;

  /// Dia do encerramento manual (RF-09, RN-13).
  final CalendarDate? encerradaEm;

  /// Instante UTC da criação, só para ordenar.
  final DateTime criadaEm;

  /// Dias de cada semana a partir do início dela; a próxima começa 7 dias
  /// depois (RN-02). Só vale com data de recorrência.
  final int diasPorSemana;

  /// Fim efetivo (RN-13): o mais cedo entre finalização e encerramento.
  CalendarDate? get fimEfetivo => switch ((dataFinalizacao, encerradaEm)) {
    (final f?, final e?) => menorData(f, e),
    (final f, final e) => f ?? e,
  };

  /// Tem cobrança semanal.
  bool get semanal => dataRecorrencia != null;

  /// Tem valor: os pagamentos viram saldo (RN-21).
  bool get temValor => valores.isNotEmpty;

  /// Valor mais recente, o que o formulário mostra.
  ValorVaquinha? get valorAtual => valores.lastOrNull;

  /// Valor que vale no período [numero], ou `null` sem valor (RN-20).
  ValorVaquinha? valorDoPeriodo(int numero) {
    ValorVaquinha? achado;
    for (final v in valores) {
      if (v.aPartirDe > numero) break;
      achado = v;
    }
    return achado ?? valores.firstOrNull;
  }

  /// Encerrada manualmente ou com a data de finalização já passada (RN-13).
  bool encerradaEmDia(CalendarDate hoje) {
    final fim = dataFinalizacao;
    return encerradaEm != null || (fim != null && hoje.isAfter(fim));
  }

  /// Cópia com os campos trocados; `() => null` limpa um campo opcional.
  Vaquinha copyWith({
    String? titulo,
    CalendarDate? Function()? dataRecorrencia,
    CalendarDate? Function()? dataFinalizacao,
    int? Function()? limiteParticipantes,
    List<ValorVaquinha>? valores,
    String? Function()? chavePix,
    String? Function()? modeloMensagem,
    CalendarDate? Function()? encerradaEm,
    int? diasPorSemana,
  }) {
    return Vaquinha(
      id: id,
      titulo: titulo ?? this.titulo,
      dataCriacao: dataCriacao,
      criadaEm: criadaEm,
      dataRecorrencia: dataRecorrencia == null
          ? this.dataRecorrencia
          : dataRecorrencia(),
      dataFinalizacao: dataFinalizacao == null
          ? this.dataFinalizacao
          : dataFinalizacao(),
      limiteParticipantes: limiteParticipantes == null
          ? this.limiteParticipantes
          : limiteParticipantes(),
      valores: valores ?? this.valores,
      chavePix: chavePix == null ? this.chavePix : chavePix(),
      modeloMensagem: modeloMensagem == null
          ? this.modeloMensagem
          : modeloMensagem(),
      encerradaEm: encerradaEm == null ? this.encerradaEm : encerradaEm(),
      diasPorSemana: diasPorSemana ?? this.diasPorSemana,
    );
  }

  @override
  List<Object?> get props => [
    id,
    titulo,
    dataRecorrencia,
    dataFinalizacao,
    limiteParticipantes,
    valores,
    chavePix,
    modeloMensagem,
    dataCriacao,
    encerradaEm,
    criadaEm,
    diasPorSemana,
  ];

  // Nomes e títulos nunca vão para logs (RNF-21).
  @override
  bool get stringify => false;
}
