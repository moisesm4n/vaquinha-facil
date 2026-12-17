import 'package:equatable/equatable.dart';
import 'package:vaquinha_facil/core/calendar/calendar_date.dart';

/// Período de cobrança: uma semana ou o período único (RN-01 a RN-03).
final class Periodo extends Equatable {
  /// Cria o período [numero], de [inicio] a [fim].
  ///
  /// [fimBloco] só é passado quando difere de [fim] (semana de 5 dias).
  const new(this.numero, this.inicio, this.fim, {this._fimBloco});

  /// Número do período, a partir de 1 (RN-02).
  final int numero;

  /// Primeiro dia.
  final CalendarDate inicio;

  /// Último dia; nulo só no período único sem data de fim.
  final CalendarDate? fim;

  final CalendarDate? _fimBloco;

  /// Último dia que ainda pertence ao período, para saber quem participa
  /// (RN-02, RN-10). Na semana de 5 dias, inclui os 2 dias seguintes.
  CalendarDate? get fimBloco => _fimBloco ?? fim;

  /// [data] cai dentro do período.
  bool contem(CalendarDate data) {
    final f = fim;
    return !data.isBefore(inicio) && (f == null || !data.isAfter(f));
  }

  /// O período já terminou em [hoje].
  bool terminouAntesDe(CalendarDate hoje) {
    final f = fim;
    return f != null && hoje.isAfter(f);
  }

  /// O período ainda não começou em [hoje] (RN-04).
  bool comecaDepoisDe(CalendarDate hoje) => inicio.isAfter(hoje);

  @override
  List<Object?> get props => [numero, inicio, fim, fimBloco];
}
