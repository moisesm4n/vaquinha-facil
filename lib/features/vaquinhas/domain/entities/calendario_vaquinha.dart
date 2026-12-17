import 'dart:math';

import 'package:vaquinha_facil/core/calendar/calendar_date.dart';
import 'package:vaquinha_facil/features/vaquinhas/domain/entities/periodo.dart';
import 'package:vaquinha_facil/features/vaquinhas/domain/entities/vaquinha.dart';

/// Calcula os períodos de uma vaquinha; nada disso é gravado (AD-02, SDD 5.2).
final class CalendarioVaquinha {
  /// Cria o calendário da [vaquinha].
  const new(this.vaquinha);

  /// Vaquinha calculada.
  final Vaquinha vaquinha;

  /// Número do período que contém [data] (RN-01, RN-02, RN-04).
  ///
  /// Na semana de 5 dias, os 2 dias seguintes ficam com a semana que acabou.
  int numeroNaData(CalendarDate data) {
    final d = vaquinha.dataRecorrencia;
    if (d == null || data.isBefore(d)) return 1;
    return data.daysSince(d) ~/ 7 + 1;
  }

  /// Último período, ou `null` se não há fim (RN-03, RN-13).
  int? get ultimoNumero {
    final f = vaquinha.fimEfetivo;
    return f == null ? null : numeroNaData(f);
  }

  /// Período atual em [hoje], nunca além do último.
  int numeroAtual(CalendarDate hoje) {
    final n = numeroNaData(hoje);
    final u = ultimoNumero;
    return u == null ? n : min(n, u);
  }

  /// Período [n] com as datas já truncadas no fim efetivo.
  Periodo periodo(int n) {
    final d = vaquinha.dataRecorrencia;
    if (d == null) return Periodo(1, vaquinha.dataCriacao, vaquinha.fimEfetivo);
    final inicio = d.addDays(7 * (n - 1));
    final fim = _truncar(inicio, inicio.addDays(vaquinha.diasPorSemana - 1));
    // O bloco tem sempre 7 dias: quem entra no fim de semana participa dela.
    final bloco = _truncar(inicio, inicio.addDays(6));
    return Periodo(n, inicio, fim, fimBloco: bloco == fim ? null : bloco);
  }

  /// [fimSemana], ou o fim efetivo se ele cair dentro da semana.
  CalendarDate _truncar(CalendarDate inicio, CalendarDate fimSemana) {
    final f = vaquinha.fimEfetivo;
    // Encerrar antes do início não encolhe a semana; só um fim dentro dela.
    final trunca = f != null && f.isBefore(fimSemana) && !f.isBefore(inicio);
    return trunca ? f : fimSemana;
  }

  /// Quantos períodos depois do atual a tela mostra (RF-29).
  static const semanasAFrente = 3;

  /// Período atual em [hoje].
  Periodo periodoAtual(CalendarDate hoje) => periodo(numeroAtual(hoje));

  /// Último período que a tela mostra: até 3 depois do atual, sem passar do
  /// último (RF-29). Sem recorrência, só existe o 1.
  int numeroMaximo(CalendarDate hoje) {
    if (vaquinha.dataRecorrencia == null) return 1;
    final n = numeroAtual(hoje) + semanasAFrente;
    final u = ultimoNumero;
    return u == null ? n : min(n, u);
  }

  /// [numero] pedido pela tela, ou o atual se for nulo ou não existir.
  int numeroValido(int? numero, CalendarDate hoje) {
    if (numero == null || numero < 1 || numero > numeroMaximo(hoje)) {
      return numeroAtual(hoje);
    }
    return numero;
  }
}
