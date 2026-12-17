import 'package:vaquinha_facil/core/calendar/calendar_date.dart';
import 'package:vaquinha_facil/core/errors/failure.dart';
import 'package:vaquinha_facil/features/pagamentos/domain/entities/pagamento.dart';
import 'package:vaquinha_facil/features/participantes/domain/entities/formulario_participante.dart';
import 'package:vaquinha_facil/features/participantes/domain/entities/participante.dart';
import 'package:vaquinha_facil/features/vaquinhas/domain/entities/calendario_vaquinha.dart';
import 'package:vaquinha_facil/features/vaquinhas/domain/entities/periodo.dart';
import 'package:vaquinha_facil/features/vaquinhas/domain/entities/vaquinha.dart';

/// Datas aceitas para a entrada de um participante (RF-13, RF-17, RN-10).
final class LimitesEntrada {
  /// Cria os limites.
  const new({
    required this.minima,
    required this.hoje,
    this.saida,
    this.primeiroPago,
    this.semanal = false,
  });

  /// Limites na [vaquinha]; ao editar, com a [saida] e os [pagamentos] dela.
  factory calcular({
    required Vaquinha vaquinha,
    required CalendarDate hoje,
    Participante? participante,
    List<Pagamento> pagamentos = const [],
  }) {
    final calendario = CalendarioVaquinha(vaquinha);
    // Pagamento de saldo (RN-21) não tem período e não limita a entrada.
    final numeros = pagamentos.map((g) => g.numeroPeriodo).whereType<int>();
    return LimitesEntrada(
      semanal: vaquinha.semanal,
      minima: menorData(vaquinha.dataCriacao, calendario.periodo(1).inicio),
      hoje: hoje,
      saida: participante?.saidaEm,
      primeiroPago: numeros.isEmpty
          ? null
          : calendario.periodo(numeros.reduce((a, b) => a < b ? a : b)),
    );
  }

  /// Início da vaquinha: a criação ou a primeira semana, o que vier antes.
  final CalendarDate minima;

  /// Hoje; a entrada não fica no futuro.
  final CalendarDate hoje;

  /// Saída da pessoa; a entrada não passa dela.
  final CalendarDate? saida;

  /// Primeiro período pago; a entrada não passa do fim do bloco dele, para a
  /// pessoa seguir devendo os períodos que já pagou (RN-10).
  final Periodo? primeiroPago;

  /// A vaquinha tem semanas; muda a explicação da data máxima.
  final bool semanal;

  /// Último dia aceito pelo [primeiroPago]; nulo se ele não tem fim.
  CalendarDate? get ultimoDiaPago => primeiroPago?.fimBloco;

  /// Última data aceita.
  CalendarDate get maxima => [hoje, ?saida, ?ultimoDiaPago].reduce(menorData);

  /// Erro da [entrada], ou `null` se ela cabe nos limites.
  ErroCampo? validar(CalendarDate entrada) {
    const campo = FormularioParticipante.campoEntrada;
    final s = saida;
    final p = ultimoDiaPago;
    if (entrada.isAfter(hoje)) {
      return ErroCampo(
        campo,
        FormularioParticipante.entradaFutura,
        dataMinima: hoje,
      );
    }
    if (s != null && entrada.isAfter(s)) {
      return ErroCampo(
        campo,
        FormularioParticipante.entradaDepoisDaSaida,
        dataMaxima: s,
      );
    }
    if (p != null && entrada.isAfter(p)) {
      return ErroCampo(
        campo,
        FormularioParticipante.entradaDepoisDePagamento,
        dataMaxima: p,
      );
    }
    if (entrada.isBefore(minima)) {
      return ErroCampo(
        campo,
        FormularioParticipante.entradaAntesDoInicio,
        dataMinima: minima,
      );
    }
    return null;
  }
}
