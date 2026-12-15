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

  @override
  List<Object?> get props => [
    participante,
    semanasPagas,
    semanasDevidas,
    totalPago,
    emAtraso,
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
    ]..sort(_ordem);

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
    );
  }

  static int _ordem(LinhaRelatorioGeral a, LinhaRelatorioGeral b) {
    final valor = b.totalPago.centavos.compareTo(a.totalPago.centavos);
    if (valor != 0) return valor;
    final semanas = b.semanasPagas.compareTo(a.semanasPagas);
    if (semanas != 0) return semanas;
    return compararNomes(a.participante.nome, b.participante.nome);
  }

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
