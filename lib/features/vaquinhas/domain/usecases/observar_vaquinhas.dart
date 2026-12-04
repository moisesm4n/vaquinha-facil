import 'package:vaquinha_facil/core/calendar/calendar_date.dart';
import 'package:vaquinha_facil/core/calendar/clock.dart';
import 'package:vaquinha_facil/core/calendar/dias.dart';
import 'package:vaquinha_facil/core/errors/result.dart';
import 'package:vaquinha_facil/core/stream/switch_map.dart';
import 'package:vaquinha_facil/core/text/ordenacao.dart';
import 'package:vaquinha_facil/features/pagamentos/domain/repositories/pagamento_repository.dart';
import 'package:vaquinha_facil/features/vaquinhas/domain/entities/calendario_vaquinha.dart';
import 'package:vaquinha_facil/features/vaquinhas/domain/entities/periodo.dart';
import 'package:vaquinha_facil/features/vaquinhas/domain/entities/vaquinha_resumo.dart';
import 'package:vaquinha_facil/features/vaquinhas/domain/repositories/vaquinha_repository.dart';

/// Vaquinhas com "X de Y pagaram" no período atual (RF-05, RF-11).
final class ObservarVaquinhas {
  /// Cria o caso de uso.
  const new(this._vaquinhas, this._pagamentos, this._clock);

  final VaquinhaRepository _vaquinhas;
  final PagamentoRepository _pagamentos;
  final Clock _clock;

  /// Ativas em ordem alfabética; encerradas da mais recente à mais antiga.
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
      return _pagamentos.watchContagens(periodos).map((contagens) {
        final resumos = [
          for (final v in lista)
            VaquinhaResumo(
              vaquinha: v,
              periodo: periodos[v.id]!,
              encerrada: v.encerradaEmDia(hoje),
              pagos: contagens[v.id]?.pagos ?? 0,
              participantes: contagens[v.id]?.participantes ?? 0,
              comecaDepois: periodos[v.id]!.comecaDepoisDe(hoje),
            ),
        ];
        final ativas = resumos.where((r) => !r.encerrada).toList()
          ..sort((a, b) => compararNomes(a.vaquinha.titulo, b.vaquinha.titulo));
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
      });
    });
  }
}
