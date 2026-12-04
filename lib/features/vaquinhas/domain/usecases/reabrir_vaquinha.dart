import 'package:vaquinha_facil/core/calendar/calendar_date.dart';
import 'package:vaquinha_facil/core/calendar/clock.dart';
import 'package:vaquinha_facil/core/errors/failure.dart';
import 'package:vaquinha_facil/core/errors/result.dart';
import 'package:vaquinha_facil/features/vaquinhas/domain/entities/formulario_vaquinha.dart';
import 'package:vaquinha_facil/features/vaquinhas/domain/entities/vaquinha.dart';
import 'package:vaquinha_facil/features/vaquinhas/domain/repositories/vaquinha_repository.dart';
import 'package:vaquinha_facil/features/vaquinhas/domain/usecases/inicio_da_ultima_semana_paga.dart';

/// Novo fim escolhido ao reabrir uma vaquinha cujo fim já passou (RN-14).
sealed class NovoFim {
  const new();
}

/// Mantém a data de finalização gravada.
final class ManterFim extends NovoFim {
  /// Cria a escolha.
  const new();
}

/// Troca a data de finalização por [data].
final class TrocarFim extends NovoFim {
  /// Cria a escolha.
  const new(this.data);

  /// Nova data de finalização.
  final CalendarDate data;
}

/// Remove a data de finalização.
final class RemoverFim extends NovoFim {
  /// Cria a escolha.
  const new();
}

/// Reabre a vaquinha (RN-14): limpa o encerramento e, se preciso, o fim.
///
/// Vaquinha que não está encerrada devolve [VaquinhaNaoEncerrada].
final class ReabrirVaquinha {
  /// Cria o caso de uso.
  const new(this._repositorio, this._clock);

  final VaquinhaRepository _repositorio;
  final Clock _clock;

  /// Reabre a vaquinha [id] com o [novoFim] escolhido.
  Future<Result<Vaquinha>> call(
    String id, {
    NovoFim novoFim = const ManterFim(),
  }) {
    return protegido(() async {
      final atual = await _repositorio.porId(id);
      if (atual == null) return const Falha(NaoEncontrado());
      final hoje = CalendarDate.hoje(_clock);
      if (!atual.encerradaEmDia(hoje)) {
        return const Falha(VaquinhaNaoEncerrada());
      }

      final fim = switch (novoFim) {
        ManterFim() => atual.dataFinalizacao,
        TrocarFim(:final data) => data,
        RemoverFim() => null,
      };
      if (fim != null && fim.isBefore(hoje)) {
        final codigo = novoFim is ManterFim
            ? FormularioVaquinha.fimObrigatorioAoReabrir
            : FormularioVaquinha.fimNoPassado;
        return Falha(
          Validacao.um(
            FormularioVaquinha.campoFinalizacao,
            codigo,
            dataMinima: hoje,
          ),
        );
      }
      final minimo = await inicioDaUltimaSemanaPaga(_repositorio, atual);
      if (fim != null && minimo != null && fim.isBefore(minimo)) {
        return Falha(
          Validacao.um(
            FormularioVaquinha.campoFinalizacao,
            FormularioVaquinha.fimAntesDeSemanaPaga,
            dataMinima: minimo,
          ),
        );
      }

      final reaberta = atual.copyWith(
        encerradaEm: () => null,
        dataFinalizacao: () => fim,
      );
      await _repositorio.salvar(reaberta);
      return Sucesso(reaberta);
    });
  }
}
