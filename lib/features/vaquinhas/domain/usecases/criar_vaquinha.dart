import 'package:vaquinha_facil/core/calendar/calendar_date.dart';
import 'package:vaquinha_facil/core/calendar/clock.dart';
import 'package:vaquinha_facil/core/errors/failure.dart';
import 'package:vaquinha_facil/core/errors/result.dart';
import 'package:vaquinha_facil/core/ids/gerador_id.dart';
import 'package:vaquinha_facil/features/vaquinhas/domain/entities/formulario_vaquinha.dart';
import 'package:vaquinha_facil/features/vaquinhas/domain/entities/valor_vaquinha.dart';
import 'package:vaquinha_facil/features/vaquinhas/domain/entities/vaquinha.dart';
import 'package:vaquinha_facil/features/vaquinhas/domain/repositories/vaquinha_repository.dart';

/// Cria uma vaquinha (RF-01 a RF-07).
final class CriarVaquinha {
  /// Cria o caso de uso.
  const new(this._repositorio, this._clock, this._ids);

  final VaquinhaRepository _repositorio;
  final Clock _clock;
  final GeradorId _ids;

  /// Valida o [formulario] e grava a vaquinha nova.
  Future<Result<Vaquinha>> call(FormularioVaquinha formulario) {
    return protegido(() async {
      final hoje = CalendarDate.hoje(_clock);
      final erros = formulario.validarCampos(inicio: hoje, fimMinimo: hoje);
      if (erros.isNotEmpty) return Falha(Validacao(erros));

      final vaquinha = Vaquinha(
        id: _ids.novo(),
        titulo: formulario.tituloLimpo,
        dataRecorrencia: formulario.dataRecorrencia,
        dataFinalizacao: formulario.dataFinalizacao,
        limiteParticipantes: formulario.limiteParticipantes,
        valores: [
          if (formulario.valor case final valor?)
            ValorVaquinha(
              aPartirDe: 1,
              modo: formulario.modoValor,
              valor: valor,
            ),
        ],
        chavePix: formulario.chavePixLimpa,
        diasPorSemana: formulario.diasGravados,
        dataCriacao: hoje,
        criadaEm: _clock.now().toUtc(),
      );
      await _repositorio.salvar(vaquinha);
      return Sucesso(vaquinha);
    });
  }
}
