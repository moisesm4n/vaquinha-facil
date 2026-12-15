import 'package:equatable/equatable.dart';
import 'package:vaquinha_facil/core/calendar/calendar_date.dart';
import 'package:vaquinha_facil/core/money/money.dart';
import 'package:vaquinha_facil/core/text/ordenacao.dart';
import 'package:vaquinha_facil/features/pagamentos/domain/entities/pagamento.dart';
import 'package:vaquinha_facil/features/pagamentos/domain/repositories/pagamento_repository.dart';
import 'package:vaquinha_facil/features/participantes/domain/entities/participante.dart';
import 'package:vaquinha_facil/features/vaquinhas/domain/entities/calendario_vaquinha.dart';
import 'package:vaquinha_facil/features/vaquinhas/domain/entities/periodo.dart';
import 'package:vaquinha_facil/features/vaquinhas/domain/entities/vaquinha.dart';

/// Uma pessoa no relatório geral (RF-38).
final class LinhaRelatorioGeral extends Equatable {
  /// Cria a linha.
  const new({
    required this.participante,
    required this.semanasPagas,
    required this.semanasDevidas,
    required this.totalPago,
    this.emAtraso,
    this.semValorAnotado = 0,
  });

  /// Quem.
  final Participante participante;

  /// Períodos já começados, em que a pessoa participa, com pagamento.
  final int semanasPagas;

  /// Períodos já começados em que a pessoa participa (RN-09, RN-10).
  final int semanasDevidas;

  /// Soma de todos os pagamentos, adiantados inclusive.
  ///
  /// Pagamento sem valor anotado conta o valor por pessoa da vaquinha.
  final Money totalPago;

  /// Valor por pessoa vezes os períodos devidos sem pagamento.
  ///
  /// Só existe com valor por pessoa na vaquinha.
  final Money? emAtraso;

  /// Pagamentos sem valor anotado numa vaquinha sem valor por pessoa.
  ///
  /// Não entram no [totalPago]; a tela avisa, para a pessoa não parecer
  /// devedora.
  final int semValorAnotado;

  @override
  List<Object?> get props => [
    participante,
    semanasPagas,
    semanasDevidas,
    totalPago,
    emAtraso,
    semValorAnotado,
  ];
}

/// Total arrecadado e quanto cada pessoa pagou, em todos os períodos (RF-38).
final class RelatorioGeral extends Equatable {
  /// Cria o relatório.
  const new({
    required this.vaquinha,
    required this.semanas,
    required this.linhas,
    required this.mostraValores,
    required this.arrecadado,
    this.falta,
  });

  /// Monta o relatório até [hoje] a partir das [pessoas] e seus pagamentos.
  ///
  /// Ordem: quem pagou mais primeiro; empate por semanas pagas e por nome.
  /// Sem valor por pessoa, o R\$ só soma o anotado: as semanas pagas vêm antes.
  factory montar({
    required Vaquinha vaquinha,
    required CalendarDate hoje,
    required List<ParticipanteComPagamentos> pessoas,
  }) {
    final calendario = CalendarioVaquinha(vaquinha);
    final comecados = [
      for (var n = 1; n <= calendario.numeroAtual(hoje); n++)
        if (calendario.periodo(n) case final p when !p.comecaDepoisDe(hoje)) p,
    ];
    final valorPorPessoa = vaquinha.valorContribuicao;

    final linhas = [
      for (final (:participante, :pagamentos) in pessoas)
        _linha(participante, pagamentos, comecados, valorPorPessoa),
    ]..sort(valorPorPessoa == null ? _ordemPorSemanas : _ordemPorValor);

    final mostraValores =
        valorPorPessoa != null ||
        pessoas.any((p) => p.pagamentos.any((g) => g.valor != null));
    return RelatorioGeral(
      vaquinha: vaquinha,
      semanas: comecados.length,
      linhas: linhas,
      mostraValores: mostraValores,
      arrecadado: linhas.fold(Money.zero, (s, l) => s + l.totalPago),
      falta: valorPorPessoa == null
          ? null
          : linhas.fold<Money>(Money.zero, (s, l) => s + l.emAtraso!),
    );
  }

  static LinhaRelatorioGeral _linha(
    Participante participante,
    List<Pagamento> pagamentos,
    List<Periodo> comecados,
    Money? valorPorPessoa,
  ) {
    final pagos = {for (final g in pagamentos) g.numeroPeriodo};
    final devidos = [
      for (final p in comecados)
        if (participante.participaDo(p)) p.numero,
    ];
    final semanasPagas = devidos.where(pagos.contains).length;
    final faltando = devidos.length - semanasPagas;
    return LinhaRelatorioGeral(
      participante: participante,
      semanasPagas: semanasPagas,
      semanasDevidas: devidos.length,
      totalPago: pagamentos.fold(
        Money.zero,
        (s, g) => s + (g.valor ?? valorPorPessoa ?? Money.zero),
      ),
      emAtraso: valorPorPessoa == null ? null : valorPorPessoa * faltando,
      semValorAnotado: valorPorPessoa == null
          ? pagamentos.where((g) => g.valor == null).length
          : 0,
    );
  }

  static int _ordemPorValor(LinhaRelatorioGeral a, LinhaRelatorioGeral b) {
    final valor = _porValor(a, b);
    if (valor != 0) return valor;
    final semanas = _porSemanas(a, b);
    if (semanas != 0) return semanas;
    return compararNomes(a.participante.nome, b.participante.nome);
  }

  static int _ordemPorSemanas(LinhaRelatorioGeral a, LinhaRelatorioGeral b) {
    final semanas = _porSemanas(a, b);
    if (semanas != 0) return semanas;
    final valor = _porValor(a, b);
    if (valor != 0) return valor;
    return compararNomes(a.participante.nome, b.participante.nome);
  }

  static int _porValor(LinhaRelatorioGeral a, LinhaRelatorioGeral b) =>
      b.totalPago.centavos.compareTo(a.totalPago.centavos);

  static int _porSemanas(LinhaRelatorioGeral a, LinhaRelatorioGeral b) =>
      b.semanasPagas.compareTo(a.semanasPagas);

  /// Vaquinha do relatório.
  final Vaquinha vaquinha;

  /// Períodos já começados até hoje.
  final int semanas;

  /// Uma linha por pessoa, quem saiu inclusive (RN-09).
  final List<LinhaRelatorioGeral> linhas;

  /// Há valor por pessoa ou algum valor anotado: mostra os valores em R$.
  final bool mostraValores;

  /// Soma do que todos pagaram.
  final Money arrecadado;

  /// Soma do que está em atraso; só com valor por pessoa.
  final Money? falta;

  @override
  List<Object?> get props => [
    vaquinha,
    semanas,
    linhas,
    mostraValores,
    arrecadado,
    falta,
  ];
}
