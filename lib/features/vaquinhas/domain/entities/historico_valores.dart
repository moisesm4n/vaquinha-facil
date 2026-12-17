import 'package:vaquinha_facil/core/calendar/calendar_date.dart';
import 'package:vaquinha_facil/core/money/money.dart';
import 'package:vaquinha_facil/features/vaquinhas/domain/entities/calendario_vaquinha.dart';
import 'package:vaquinha_facil/features/vaquinhas/domain/entities/valor_vaquinha.dart';
import 'package:vaquinha_facil/features/vaquinhas/domain/entities/vaquinha.dart';

/// Regras de troca do valor da vaquinha (RN-20).
extension HistoricoValores on Vaquinha {
  /// Primeiro período em que um valor novo valeria.
  ///
  /// Sem pagamentos, sem valor anterior ou sem recorrência, vale desde o 1;
  /// senão, da próxima semana em diante (a atual, se ainda não começou).
  int inicioDoNovoValor({
    required bool temPagamentos,
    required CalendarDate hoje,
  }) {
    if (!temPagamentos || !temValor || !semanal) return 1;
    final calendario = CalendarioVaquinha(this);
    final atual = calendario.numeroAtual(hoje);
    return calendario.periodo(atual).comecaDepoisDe(hoje) ? atual : atual + 1;
  }

  /// O valor novo começaria depois do último período: a vaquinha termina
  /// antes dele e a troca não teria efeito (RN-20).
  bool valorNovoSemPeriodo(
    ModoValor modo,
    Money? valor, {
    required bool temPagamentos,
    required CalendarDate hoje,
  }) {
    final atual = valorAtual;
    if (valor == null || atual == null || atual.mesmoQue(modo, valor)) {
      return false;
    }
    final ultimo = CalendarioVaquinha(this).ultimoNumero;
    final inicio = inicioDoNovoValor(temPagamentos: temPagamentos, hoje: hoje);
    return ultimo != null && inicio > ultimo;
  }

  /// Valores depois de o organizador escolher [modo] e [valor].
  ///
  /// [valor] nulo tira o valor; quem chama barra isso com pagamentos.
  List<ValorVaquinha> comValor(
    ModoValor modo,
    Money? valor, {
    required bool temPagamentos,
    required CalendarDate hoje,
  }) {
    if (valor == null) return const [];
    final atual = valorAtual;
    if (atual != null && atual.mesmoQue(modo, valor)) return valores;
    final inicio = inicioDoNovoValor(temPagamentos: temPagamentos, hoje: hoje);
    return [
      for (final v in valores)
        if (v.aPartirDe < inicio) v,
      ValorVaquinha(aPartirDe: inicio, modo: modo, valor: valor),
    ];
  }
}
