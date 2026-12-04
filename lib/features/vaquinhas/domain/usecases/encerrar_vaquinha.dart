import 'package:vaquinha_facil/core/calendar/calendar_date.dart';
import 'package:vaquinha_facil/core/calendar/clock.dart';
import 'package:vaquinha_facil/core/errors/failure.dart';
import 'package:vaquinha_facil/core/errors/result.dart';
import 'package:vaquinha_facil/features/vaquinhas/domain/entities/vaquinha.dart';
import 'package:vaquinha_facil/features/vaquinhas/domain/repositories/vaquinha_repository.dart';

/// Encerra a vaquinha hoje, sem mudar a data de finalização (RF-09, RN-13).
final class EncerrarVaquinha {
  /// Cria o caso de uso.
  const new(this._repositorio, this._clock);

  final VaquinhaRepository _repositorio;
  final Clock _clock;

  /// Encerra a vaquinha [id]; se já está, devolve [VaquinhaEncerrada].
  Future<Result<Vaquinha>> call(String id) {
    return protegido(() async {
      final atual = await _repositorio.porId(id);
      if (atual == null) return const Falha(NaoEncontrado());
      final hoje = CalendarDate.hoje(_clock);
      if (atual.encerradaEmDia(hoje)) return const Falha(VaquinhaEncerrada());
      final encerrada = atual.copyWith(encerradaEm: () => hoje);
      await _repositorio.salvar(encerrada);
      return Sucesso(encerrada);
    });
  }
}
