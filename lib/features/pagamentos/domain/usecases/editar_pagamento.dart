import 'package:vaquinha_facil/core/calendar/calendar_date.dart';
import 'package:vaquinha_facil/core/calendar/clock.dart';
import 'package:vaquinha_facil/core/errors/failure.dart';
import 'package:vaquinha_facil/core/errors/result.dart';
import 'package:vaquinha_facil/features/pagamentos/domain/entities/formulario_pagamento.dart';
import 'package:vaquinha_facil/features/pagamentos/domain/entities/pagamento.dart';
import 'package:vaquinha_facil/features/pagamentos/domain/repositories/pagamento_repository.dart';

/// Altera data, valor, forma ou observação de um pagamento (RF-22).
final class EditarPagamento {
  /// Cria o caso de uso.
  const new(this._pagamentos, this._clock);

  final PagamentoRepository _pagamentos;
  final Clock _clock;

  /// Aplica o [formulario] ao pagamento [id]; o período não muda.
  Future<Result<Pagamento>> call(String id, FormularioPagamento formulario) {
    return protegido(() async {
      final atual = await _pagamentos.porId(id);
      if (atual == null) return const Falha(NaoEncontrado());
      final erros = formulario.validar(CalendarDate.hoje(_clock));
      // Pagamento de saldo sem valor não quitaria nada (RN-21).
      if (atual.numeroPeriodo == null && formulario.valor == null) {
        erros.add(
          const ErroCampo(
            FormularioPagamento.campoValor,
            FormularioPagamento.valorObrigatorio,
          ),
        );
      }
      if (erros.isNotEmpty) return Falha(Validacao(erros));

      final editado = Pagamento(
        id: atual.id,
        participanteId: atual.participanteId,
        numeroPeriodo: atual.numeroPeriodo,
        dataPagamento: formulario.dataPagamento,
        valor: formulario.valor,
        forma: formulario.forma,
        observacao: formulario.observacaoLimpa,
        registradoEm: atual.registradoEm,
      );
      await _pagamentos.atualizar(editado);
      return Sucesso(editado);
    });
  }
}
