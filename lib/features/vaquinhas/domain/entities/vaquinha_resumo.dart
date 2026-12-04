import 'package:equatable/equatable.dart';
import 'package:vaquinha_facil/features/vaquinhas/domain/entities/periodo.dart';
import 'package:vaquinha_facil/features/vaquinhas/domain/entities/vaquinha.dart';

/// Vaquinha com o resumo do período atual, para o Início (RF-05, RF-11).
final class VaquinhaResumo extends Equatable {
  /// Cria o resumo.
  const new({
    required this.vaquinha,
    required this.periodo,
    required this.encerrada,
    required this.pagos,
    required this.participantes,
    required this.comecaDepois,
    required this.ultimaAtividade,
  });

  /// Vaquinha resumida.
  final Vaquinha vaquinha;

  /// Período atual.
  final Periodo periodo;

  /// Encerrada em hoje (RN-13).
  final bool encerrada;

  /// Quantos pagaram no período.
  final int pagos;

  /// Quantos participam do período.
  final int participantes;

  /// O período 1 ainda não começou: "Começa em dd/mm" (RN-04).
  final bool comecaDepois;

  /// Criação ou último pagamento registrado, o que for mais recente.
  final DateTime ultimaAtividade;

  /// Quantos ainda não pagaram.
  int get faltam => participantes - pagos;

  @override
  List<Object?> get props => [
    vaquinha,
    periodo,
    encerrada,
    pagos,
    participantes,
    comecaDepois,
    ultimaAtividade,
  ];
}

/// Vaquinhas do Início, separadas em ativas e encerradas (RF-11).
typedef ListaDeVaquinhas = ({
  List<VaquinhaResumo> ativas,
  List<VaquinhaResumo> encerradas,
});
