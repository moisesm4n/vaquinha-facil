import 'package:vaquinha_facil/core/calendar/calendar_date.dart';
import 'package:vaquinha_facil/core/calendar/clock.dart';
import 'package:vaquinha_facil/core/calendar/dias.dart';
import 'package:vaquinha_facil/core/errors/failure.dart';
import 'package:vaquinha_facil/core/errors/result.dart';
import 'package:vaquinha_facil/core/stream/switch_map.dart';
import 'package:vaquinha_facil/features/pagamentos/domain/repositories/pagamento_repository.dart';
import 'package:vaquinha_facil/features/relatorio/domain/entities/relatorio_periodo.dart';
import 'package:vaquinha_facil/features/vaquinhas/domain/entities/calendario_vaquinha.dart';
import 'package:vaquinha_facil/features/vaquinhas/domain/repositories/vaquinha_repository.dart';

/// Relatório de um período, refeito a cada mudança no banco (RF-28 a RF-30).
final class ObservarRelatorioPeriodo {
  /// Cria o caso de uso.
  const new(this._vaquinhas, this._pagamentos, this._clock);

  final VaquinhaRepository _vaquinhas;
  final PagamentoRepository _pagamentos;
  final Clock _clock;

  /// Relatório do período [numero] da vaquinha [vaquinhaId].
  ///
  /// Número nulo, menor que 1 ou além de 3 semanas depois do atual abre o
  /// atual (RF-29, SDD 7.1).
  /// Recalcula na virada do dia; erros viram `ErroInesperado` (SDD 10.1).
  Stream<Result<RelatorioPeriodo>> call(String vaquinhaId, {int? numero}) {
    return observarDias(_clock)
        .switchMap((hoje) => _observar(vaquinhaId, numero, hoje))
        .protegido();
  }

  Stream<Result<RelatorioPeriodo>> _observar(
    String vaquinhaId,
    int? numero,
    CalendarDate hoje,
  ) {
    return _vaquinhas.watchPorId(vaquinhaId).switchMap((vaquinha) {
      if (vaquinha == null) {
        return Stream.value(const Falha<RelatorioPeriodo>(NaoEncontrado()));
      }
      final calendario = CalendarioVaquinha(vaquinha);
      final atual = calendario.numeroAtual(hoje);
      final periodo = calendario.periodo(calendario.numeroValido(numero, hoje));
      return _pagamentos
          .watchPorParticipante(vaquinhaId)
          .map(
            (participantes) => Sucesso(
              RelatorioPeriodo.montar(
                vaquinha: vaquinha,
                periodo: periodo,
                numeroAtual: atual,
                numeroMaximo: calendario.numeroMaximo(hoje),
                hoje: hoje,
                participantes: participantes,
              ),
            ),
          );
    });
  }
}
