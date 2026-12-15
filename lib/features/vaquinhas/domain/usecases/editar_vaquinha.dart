import 'package:vaquinha_facil/core/errors/failure.dart';
import 'package:vaquinha_facil/core/errors/result.dart';
import 'package:vaquinha_facil/features/participantes/domain/repositories/participante_repository.dart';
import 'package:vaquinha_facil/features/vaquinhas/domain/entities/formulario_vaquinha.dart';
import 'package:vaquinha_facil/features/vaquinhas/domain/entities/vaquinha.dart';
import 'package:vaquinha_facil/features/vaquinhas/domain/repositories/vaquinha_repository.dart';
import 'package:vaquinha_facil/features/vaquinhas/domain/usecases/inicio_da_ultima_semana_paga.dart';

/// Edita uma vaquinha (RF-08), respeitando RN-05, RN-06 e RN-19.
final class EditarVaquinha {
  /// Cria o caso de uso.
  const new(this._vaquinhas, this._participantes);

  final VaquinhaRepository _vaquinhas;
  final ParticipanteRepository _participantes;

  /// Aplica o [formulario] à vaquinha [id].
  Future<Result<Vaquinha>> call(String id, FormularioVaquinha formulario) {
    return protegido(() async {
      final atual = await _vaquinhas.porId(id);
      if (atual == null) return const Falha(NaoEncontrado());

      final recorrenciaMudou =
          formulario.dataRecorrencia != atual.dataRecorrencia;
      if (recorrenciaMudou && await _vaquinhas.temPagamentos(id)) {
        return const Falha(RecorrenciaBloqueada());
      }

      final erros = formulario.validarCampos(inicio: atual.dataCriacao);

      final limite = formulario.limiteParticipantes;
      if (limite != null &&
          !erros.any((e) => e.campo == FormularioVaquinha.campoLimite)) {
        final ativos = await _participantes.contarAtivos(id);
        if (limite < ativos) {
          erros.add(
            ErroCampo(
              FormularioVaquinha.campoLimite,
              FormularioVaquinha.limiteAbaixoDosAtivos,
              numero: ativos,
            ),
          );
        }
      }

      final fim = formulario.dataFinalizacao;
      final minimo = await inicioDaUltimaSemanaPaga(_vaquinhas, atual);
      if (fim != null &&
          minimo != null &&
          fim.isBefore(minimo) &&
          !erros.any((e) => e.campo == FormularioVaquinha.campoFinalizacao)) {
        erros.add(
          ErroCampo(
            FormularioVaquinha.campoFinalizacao,
            FormularioVaquinha.fimAntesDeSemanaPaga,
            dataMinima: minimo,
          ),
        );
      }
      if (erros.isNotEmpty) return Falha(Validacao(erros));

      final editada = atual.copyWith(
        titulo: formulario.tituloLimpo,
        dataRecorrencia: () => formulario.dataRecorrencia,
        dataFinalizacao: () => formulario.dataFinalizacao,
        limiteParticipantes: () => formulario.limiteParticipantes,
        valorContribuicao: () => formulario.valorContribuicao,
        chavePix: () => formulario.chavePixLimpa,
        // Muda o fim das semanas, não os números: pode mesmo com pagamentos.
        diasPorSemana: formulario.diasGravados,
      );
      await _vaquinhas.salvar(editada);
      return Sucesso(editada);
    });
  }
}
