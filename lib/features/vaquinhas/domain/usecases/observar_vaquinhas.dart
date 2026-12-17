import 'package:vaquinha_facil/core/calendar/calendar_date.dart';
import 'package:vaquinha_facil/core/calendar/clock.dart';
import 'package:vaquinha_facil/core/calendar/dias.dart';
import 'package:vaquinha_facil/core/errors/result.dart';
import 'package:vaquinha_facil/core/stream/switch_map.dart';
import 'package:vaquinha_facil/core/text/ordenacao.dart';
import 'package:vaquinha_facil/features/pagamentos/domain/entities/saldo.dart';
import 'package:vaquinha_facil/features/pagamentos/domain/repositories/pagamento_repository.dart';
import 'package:vaquinha_facil/features/vaquinhas/domain/entities/calendario_vaquinha.dart';
import 'package:vaquinha_facil/features/vaquinhas/domain/entities/periodo.dart';
import 'package:vaquinha_facil/features/vaquinhas/domain/entities/vaquinha.dart';
import 'package:vaquinha_facil/features/vaquinhas/domain/entities/vaquinha_resumo.dart';
import 'package:vaquinha_facil/features/vaquinhas/domain/repositories/vaquinha_repository.dart';

/// Vaquinhas com "X de Y pagaram" no período atual (RF-05, RF-11).
///
/// Com valor, pagou quem tem a semana atual toda coberta pelo saldo (RN-21).
final class ObservarVaquinhas {
  /// Cria o caso de uso.
  const new(this._vaquinhas, this._pagamentos, this._clock);

  final VaquinhaRepository _vaquinhas;
  final PagamentoRepository _pagamentos;
  final Clock _clock;

  /// Ativas da usada por último à menos (Design 5.2); encerradas do fim
  /// mais recente ao mais antigo.
  ///
  /// Recalcula na virada do dia; erros viram `ErroInesperado` (SDD 10.1).
  Stream<Result<ListaDeVaquinhas>> call() {
    return observarDias(_clock)
        .switchMap(_observar)
        .map<Result<ListaDeVaquinhas>>(Sucesso.new)
        .protegido();
  }

  Stream<ListaDeVaquinhas> _observar(CalendarDate hoje) {
    return _vaquinhas.watchTodas().switchMap((lista) {
      final periodos = <String, Periodo>{
        for (final v in lista) v.id: CalendarioVaquinha(v).periodoAtual(hoje),
      };
      final comValor = {
        for (final v in lista)
          if (v.temValor) v.id,
      };
      // Um stream novo a cada contagem: o switchMap ouve cada um uma vez só.
      Stream<Map<String, List<TotalPago>>> totais() => comValor.isEmpty
          ? Stream.value(const {})
          : _pagamentos.watchTotais(comValor);
      return _pagamentos
          .watchContagens(periodos)
          .switchMap(
            (contagens) => totais().map((totais) {
              int pagos(Vaquinha v) {
                final pessoas = totais[v.id];
                if (pessoas == null) return contagens[v.id]?.pagos ?? 0;
                final devidos = TabelaDevidos(v, [
                  for (final p in pessoas) p.participante,
                ]);
                final periodo = periodos[v.id]!;
                return pessoas.where((p) {
                  if (!p.participante.participaDo(periodo)) return false;
                  final saldo = SaldoParticipante.doTotal(
                    devidos: devidos,
                    participante: p.participante,
                    livre: p.livre,
                    marcados: p.marcados,
                    hoje: hoje,
                    ate: periodo.numero,
                  );
                  return saldo.semana(periodo.numero)?.paga ?? false;
                }).length;
              }

              final resumos = [
                for (final v in lista)
                  VaquinhaResumo(
                    vaquinha: v,
                    periodo: periodos[v.id]!,
                    encerrada: v.encerradaEmDia(hoje),
                    pagos: pagos(v),
                    participantes: contagens[v.id]?.participantes ?? 0,
                    comecaDepois: periodos[v.id]!.comecaDepoisDe(hoje),
                    ultimaAtividade: _maisRecente(
                      v.criadaEm,
                      contagens[v.id]?.ultimoPagamento,
                    ),
                  ),
              ];
              final ativas = resumos.where((r) => !r.encerrada).toList()
                ..sort((a, b) {
                  final r = b.ultimaAtividade.compareTo(a.ultimaAtividade);
                  return r != 0
                      ? r
                      : compararNomes(a.vaquinha.titulo, b.vaquinha.titulo);
                });
              final encerradas = resumos.where((r) => r.encerrada).toList()
                ..sort((a, b) {
                  final fimA = a.vaquinha.fimEfetivo!;
                  final fimB = b.vaquinha.fimEfetivo!;
                  final r = fimB.compareTo(fimA);
                  return r != 0
                      ? r
                      : compararNomes(a.vaquinha.titulo, b.vaquinha.titulo);
                });
              return (ativas: ativas, encerradas: encerradas);
            }),
          );
    });
  }

  static DateTime _maisRecente(DateTime criadaEm, DateTime? ultimoPagamento) =>
      ultimoPagamento != null && ultimoPagamento.isAfter(criadaEm)
      ? ultimoPagamento
      : criadaEm;
}
