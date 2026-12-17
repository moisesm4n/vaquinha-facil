import 'package:equatable/equatable.dart';
import 'package:vaquinha_facil/core/calendar/calendar_date.dart';
import 'package:vaquinha_facil/core/money/money.dart';
import 'package:vaquinha_facil/features/pagamentos/domain/entities/pagamento.dart';
import 'package:vaquinha_facil/features/participantes/domain/entities/participante.dart';
import 'package:vaquinha_facil/features/vaquinhas/domain/entities/calendario_vaquinha.dart';
import 'package:vaquinha_facil/features/vaquinhas/domain/entities/periodo.dart';
import 'package:vaquinha_facil/features/vaquinhas/domain/entities/valor_vaquinha.dart';
import 'package:vaquinha_facil/features/vaquinhas/domain/entities/vaquinha.dart';

/// Quanto cada pessoa deve em cada período (RF-06, RN-20, RN-22).
///
/// Guarda quantos participam de cada período, para dividir o total uma vez.
final class TabelaDevidos {
  /// Cria a tabela da [vaquinha] com todos os [participantes] dela.
  new(this.vaquinha, this.participantes)
    : calendario = CalendarioVaquinha(vaquinha);

  /// Vaquinha calculada.
  final Vaquinha vaquinha;

  /// Todos os participantes, quem saiu inclusive.
  final List<Participante> participantes;

  /// Calendário da vaquinha.
  final CalendarioVaquinha calendario;

  final _quantos = <int, int>{};

  /// Valor que [participante] deve no [periodo]: nulo se a vaquinha não tem
  /// valor, zero se a pessoa não participa dele.
  Money? devido(Participante participante, Periodo periodo) {
    final v = vaquinha.valorDoPeriodo(periodo.numero);
    if (v == null) return null;
    if (!participante.participaDo(periodo)) return Money.zero;
    return _parte(v, periodo);
  }

  /// Parte de cada pessoa no [periodo]; nulo sem valor ou sem ninguém.
  Money? porPessoa(Periodo periodo) {
    final v = vaquinha.valorDoPeriodo(periodo.numero);
    if (v == null) return null;
    if (v.modo == ModoValor.total && _participam(periodo) == 0) return null;
    return _parte(v, periodo);
  }

  Money _parte(ValorVaquinha v, Periodo periodo) => switch (v.modo) {
    ModoValor.porPessoa => v.valor,
    ModoValor.total => v.valor.dividido(_participam(periodo)),
  };

  int _participam(Periodo periodo) => _quantos.putIfAbsent(
    periodo.numero,
    () => participantes.where((p) => p.participaDo(periodo)).length,
  );
}

/// Pagamento com período, só com o número e o valor anotado (Início).
typedef PagamentoMarcado = ({int numero, Money? valor});

/// Um período no saldo de uma pessoa (RN-21).
final class SemanaDoSaldo extends Equatable {
  /// Cria o item.
  const new({
    required this.periodo,
    required this.devido,
    required this.coberto,
    this.quitadaPor,
  });

  /// Período.
  final Periodo periodo;

  /// Quanto a pessoa deve nele.
  final Money devido;

  /// Quanto do saldo foi para ele.
  final Money coberto;

  /// Pagamento que completou o período; nulo se ainda falta.
  final Pagamento? quitadaPor;

  /// O que falta pagar.
  Money get falta => (devido - coberto).naoNegativo;

  /// Coberto por inteiro.
  bool get paga => !falta.positivo;

  /// Coberto só em parte (RN-21).
  bool get parcial => coberto.positivo && !paga;

  @override
  List<Object?> get props => [periodo, devido, coberto, quitadaPor];
}

/// Saldo de uma pessoa numa vaquinha com valor (RN-21).
///
/// Pagamento com período quita primeiro o seu período. O resto do dinheiro
/// quita sempre o período em aberto mais antigo; o que sobra dos períodos
/// já começados é crédito.
final class SaldoParticipante extends Equatable {
  /// Cria o saldo.
  const new({
    required this.semanas,
    required this.totalPago,
    required this.devidoAteHoje,
    required this.emAberto,
  });

  /// Saldo de [participante] com os [pagamentos] dele, até o período [ate].
  ///
  /// Pagamento sem valor anotado (de antes do valor) vale o devido do
  /// período que marcou (RN-20).
  factory calcular({
    required TabelaDevidos devidos,
    required Participante participante,
    required List<Pagamento> pagamentos,
    required CalendarDate hoje,
    required int ate,
  }) {
    final ordenados = [...pagamentos]
      ..sort((a, b) {
        final d = a.dataPagamento.compareTo(b.dataPagamento);
        return d != 0 ? d : a.registradoEm.compareTo(b.registradoEm);
      });
    Money valorDe(Pagamento g) {
      if (g.valor case final v?) return v;
      final n = g.numeroPeriodo;
      if (n == null) return Money.zero;
      return devidos.devido(participante, devidos.calendario.periodo(n)) ??
          Money.zero;
    }

    return SaldoParticipante._alocar(
      devidos: devidos,
      participante: participante,
      entradas: [for (final g in ordenados) (valorDe(g), g, g.numeroPeriodo)],
      hoje: hoje,
      ate: ate,
    );
  }

  /// Saldo só com somas, sem saber de que pagamentos (Início).
  ///
  /// [livre] é a soma dos pagamentos sem período; [marcados], os pagamentos
  /// com período, que valem como em `calcular`.
  factory doTotal({
    required TabelaDevidos devidos,
    required Participante participante,
    required Money livre,
    required CalendarDate hoje,
    required int ate,
    List<PagamentoMarcado> marcados = const [],
  }) {
    Money valorDe(PagamentoMarcado m) =>
        m.valor ??
        devidos.devido(participante, devidos.calendario.periodo(m.numero)) ??
        Money.zero;
    return SaldoParticipante._alocar(
      devidos: devidos,
      participante: participante,
      entradas: [
        for (final m in marcados) (valorDe(m), null, m.numero),
        (livre, null, null),
      ],
      hoje: hoje,
      ate: ate,
    );
  }

  factory _alocar({
    required TabelaDevidos devidos,
    required Participante participante,
    required List<(Money, Pagamento?, int?)> entradas,
    required CalendarDate hoje,
    required int ate,
  }) {
    final periodos = [
      for (var n = 1; n <= ate; n++)
        if (devidos.calendario.periodo(n) case final p
            when participante.participaDo(p))
          p,
    ];
    final devido = [
      for (final p in periodos) devidos.devido(participante, p) ?? Money.zero,
    ];
    final coberto = List.filled(periodos.length, Money.zero);
    final quitadaPor = List<Pagamento?>.filled(periodos.length, null);

    // Cobre até o devido de [k] e devolve o que sobrou.
    Money cobrir(int k, Money valor, Pagamento? origem) {
      final usado = valor.menorQue(devido[k] - coberto[k]);
      coberto[k] += usado;
      if (usado.positivo && coberto[k] == devido[k]) quitadaPor[k] = origem;
      return valor - usado;
    }

    // Primeiro, cada pagamento com período quita o seu (RN-21).
    final indice = {
      for (var k = 0; k < periodos.length; k++) periodos[k].numero: k,
    };
    var total = Money.zero;
    final livres = <(Money, Pagamento?)>[];
    for (final (valor, origem, numero) in entradas) {
      total += valor;
      final k = indice[numero];
      final resto = k == null ? valor : cobrir(k, valor, origem);
      if (resto.positivo) livres.add((resto, origem));
    }
    // Depois, o resto quita do período em aberto mais antigo (RN-21).
    var i = 0;
    for (final (valor, origem) in livres) {
      var resto = valor;
      while (resto.positivo && i < periodos.length) {
        resto = cobrir(i, resto, origem);
        if (coberto[i] == devido[i]) i++;
      }
    }

    var devidoAteHoje = Money.zero;
    var emAberto = Money.zero;
    final semanas = <SemanaDoSaldo>[];
    for (var k = 0; k < periodos.length; k++) {
      final semana = SemanaDoSaldo(
        periodo: periodos[k],
        devido: devido[k],
        coberto: coberto[k],
        quitadaPor: quitadaPor[k],
      );
      semanas.add(semana);
      if (!periodos[k].comecaDepoisDe(hoje)) {
        devidoAteHoje += devido[k];
        emAberto += semana.falta;
      }
    }
    return SaldoParticipante(
      semanas: semanas,
      totalPago: total,
      devidoAteHoje: devidoAteHoje,
      emAberto: emAberto,
    );
  }

  /// Períodos em que a pessoa participa, do primeiro ao último calculado.
  final List<SemanaDoSaldo> semanas;

  /// Soma de tudo o que a pessoa pagou.
  final Money totalPago;

  /// Soma do devido nos períodos já começados.
  final Money devidoAteHoje;

  /// O que falta nos períodos já começados.
  final Money emAberto;

  /// O que sobra depois dos períodos já começados.
  Money get credito => (totalPago - devidoAteHoje).naoNegativo;

  /// O período [numero], ou `null` se a pessoa não participa dele.
  SemanaDoSaldo? semana(int numero) =>
      semanas.where((s) => s.periodo.numero == numero).firstOrNull;

  /// Quanto falta para deixar quitado tudo até o período [numero].
  Money faltaAte(int numero) => semanas
      .where((s) => s.periodo.numero <= numero)
      .fold(Money.zero, (soma, s) => soma + s.falta);

  /// Períodos antes de [numero] ainda com algo a pagar.
  List<Periodo> abertosAntesDe(int numero) => [
    for (final s in semanas)
      if (s.periodo.numero < numero && !s.paga) s.periodo,
  ];

  @override
  List<Object?> get props => [semanas, totalPago, devidoAteHoje, emAberto];
}
