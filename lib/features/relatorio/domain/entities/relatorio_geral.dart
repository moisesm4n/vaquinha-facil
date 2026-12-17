import 'package:equatable/equatable.dart';
import 'package:vaquinha_facil/core/calendar/calendar_date.dart';
import 'package:vaquinha_facil/core/money/money.dart';
import 'package:vaquinha_facil/core/text/ordenacao.dart';
import 'package:vaquinha_facil/features/pagamentos/domain/entities/pagamento.dart';
import 'package:vaquinha_facil/features/pagamentos/domain/entities/saldo.dart';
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
    this.credito,
    this.semValorAnotado = 0,
  });

  /// Quem.
  final Participante participante;

  /// Períodos já começados, em que a pessoa participa, pagos por inteiro.
  final int semanasPagas;

  /// Períodos já começados em que a pessoa participa (RN-09, RN-10).
  final int semanasDevidas;

  /// Soma de todos os pagamentos, adiantados inclusive.
  ///
  /// Com valor, pagamento sem valor anotado conta o devido do período dele.
  final Money totalPago;

  /// O que falta nos períodos já começados; só com valor (RN-21).
  final Money? emAtraso;

  /// O que sobra depois dos períodos já começados; só com valor (RN-21).
  final Money? credito;

  /// Pagamentos sem valor anotado numa vaquinha sem valor.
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
    credito,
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
  /// Sem valor, o R\$ só soma o anotado: as semanas pagas vêm antes.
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
    final todos = [for (final p in pessoas) p.participante];
    final devidos = TabelaDevidos(vaquinha, todos);
    final ate = calendario.numeroAtual(hoje);

    final linhas = [
      for (final (:participante, :pagamentos) in pessoas)
        if (vaquinha.temValor)
          _linhaComValor(devidos, participante, pagamentos, hoje, ate)
        else
          _linhaSemValor(participante, pagamentos, comecados),
    ]..sort(vaquinha.temValor ? _ordemPorValor : _ordemPorSemanas);

    final mostraValores =
        vaquinha.temValor ||
        pessoas.any((p) => p.pagamentos.any((g) => g.valor != null));
    return RelatorioGeral(
      vaquinha: vaquinha,
      semanas: comecados.length,
      linhas: linhas,
      mostraValores: mostraValores,
      arrecadado: linhas.fold(Money.zero, (s, l) => s + l.totalPago),
      falta: vaquinha.temValor
          ? linhas.fold<Money>(Money.zero, (s, l) => s + l.emAtraso!)
          : null,
    );
  }

  static LinhaRelatorioGeral _linhaComValor(
    TabelaDevidos devidos,
    Participante participante,
    List<Pagamento> pagamentos,
    CalendarDate hoje,
    int ate,
  ) {
    final saldo = SaldoParticipante.calcular(
      devidos: devidos,
      participante: participante,
      pagamentos: pagamentos,
      hoje: hoje,
      ate: ate,
    );
    final comecadas = [
      for (final s in saldo.semanas)
        if (!s.periodo.comecaDepoisDe(hoje)) s,
    ];
    return LinhaRelatorioGeral(
      participante: participante,
      semanasPagas: comecadas.where((s) => s.paga).length,
      semanasDevidas: comecadas.length,
      totalPago: saldo.totalPago,
      emAtraso: saldo.emAberto,
      credito: saldo.credito,
    );
  }

  static LinhaRelatorioGeral _linhaSemValor(
    Participante participante,
    List<Pagamento> pagamentos,
    List<Periodo> comecados,
  ) {
    final pagos = {for (final g in pagamentos) g.numeroPeriodo};
    final devidos = [
      for (final p in comecados)
        if (participante.participaDo(p)) p.numero,
    ];
    return LinhaRelatorioGeral(
      participante: participante,
      semanasPagas: devidos.where(pagos.contains).length,
      semanasDevidas: devidos.length,
      totalPago: pagamentos.fold(
        Money.zero,
        (s, g) => s + (g.valor ?? Money.zero),
      ),
      semValorAnotado: pagamentos.where((g) => g.valor == null).length,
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

  /// Há valor na vaquinha ou algum valor anotado: mostra os valores em R$.
  final bool mostraValores;

  /// Soma do que todos pagaram.
  final Money arrecadado;

  /// Soma do que está em atraso; só com valor.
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
