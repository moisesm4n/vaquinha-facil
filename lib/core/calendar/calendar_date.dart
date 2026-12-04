import 'package:equatable/equatable.dart';
import 'package:vaquinha_facil/core/calendar/clock.dart';

/// Data de calendário sem hora, no fuso do aparelho (RN-17, AD-05).
///
/// Gravada como texto ISO `AAAA-MM-DD`; as contas usam UTC por dentro,
/// para que o horário de verão nunca desloque um dia.
final class CalendarDate extends Equatable implements Comparable<CalendarDate> {
  /// Cria a data; recusa dias que não existem, como 31/02.
  factory(int ano, int mes, int dia) {
    final utc = DateTime.utc(ano, mes, dia);
    if (utc.year != ano || utc.month != mes || utc.day != dia) {
      throw ArgumentError('Data inexistente: $ano-$mes-$dia');
    }
    return CalendarDate._(ano, mes, dia);
  }

  /// Dia do calendário de [instante], nos campos do próprio [DateTime].
  factory fromDateTime(DateTime instante) {
    final local = instante.isUtc ? instante.toLocal() : instante;
    return CalendarDate._(local.year, local.month, local.day);
  }

  /// Hoje no fuso do aparelho, pelo [clock].
  factory hoje(Clock clock) => CalendarDate.fromDateTime(clock.now());

  /// Lê `AAAA-MM-DD`; qualquer outro formato é erro.
  factory parse(String iso) {
    final m = _iso.firstMatch(iso);
    if (m == null) throw FormatException('Data ISO inválida', iso);
    return CalendarDate(
      int.parse(m.group(1)!),
      int.parse(m.group(2)!),
      int.parse(m.group(3)!),
    );
  }

  const new _(this.ano, this.mes, this.dia);

  static final _iso = RegExp(r'^(\d{4})-(\d{2})-(\d{2})$');

  /// Ano com 4 dígitos.
  final int ano;

  /// Mês de 1 a 12.
  final int mes;

  /// Dia do mês.
  final int dia;

  DateTime get _utc => DateTime.utc(ano, mes, dia);

  /// Dia da semana, de 1 (segunda) a 7 (domingo).
  int get diaDaSemana => _utc.weekday;

  /// Data [dias] depois desta (negativo volta no tempo).
  CalendarDate addDays(int dias) {
    final d = _utc.add(Duration(days: dias));
    return CalendarDate._(d.year, d.month, d.day);
  }

  /// Quantos dias se passaram de [outra] até esta.
  int daysSince(CalendarDate outra) => _utc.difference(outra._utc).inDays;

  /// Esta data vem antes de [outra].
  bool isBefore(CalendarDate outra) => compareTo(outra) < 0;

  /// Esta data vem depois de [outra].
  bool isAfter(CalendarDate outra) => compareTo(outra) > 0;

  /// Texto `AAAA-MM-DD`, usado no banco e no backup.
  String toIso() =>
      '${ano.toString().padLeft(4, '0')}-${_dois(mes)}-${_dois(dia)}';

  /// Texto `dd/mm`, usado em "Semana de dd/mm a dd/mm".
  String get ddMm => '${_dois(dia)}/${_dois(mes)}';

  /// Texto `dd/mm/aaaa` (RN-17).
  String get ddMmAaaa => '$ddMm/$ano';

  static String _dois(int n) => n.toString().padLeft(2, '0');

  @override
  int compareTo(CalendarDate other) {
    if (ano != other.ano) return ano.compareTo(other.ano);
    if (mes != other.mes) return mes.compareTo(other.mes);
    return dia.compareTo(other.dia);
  }

  @override
  List<Object> get props => [ano, mes, dia];

  @override
  String toString() => toIso();
}

/// Menor de duas datas.
CalendarDate menorData(CalendarDate a, CalendarDate b) => a.isBefore(b) ? a : b;

/// Maior de duas datas.
CalendarDate maiorData(CalendarDate a, CalendarDate b) => a.isAfter(b) ? a : b;
