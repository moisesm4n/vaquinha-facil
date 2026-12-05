import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:vaquinha_facil/core/errors/result.dart';
import 'package:vaquinha_facil/features/configuracoes/domain/entities/tamanho_texto.dart';
import 'package:vaquinha_facil/features/configuracoes/domain/usecases/preferencias.dart';

/// Preferências que valem para o app todo (SDD 7.2).
final class PreferenciasState extends Equatable {
  /// Cria o estado.
  const new({
    this.tamanhoTexto = TamanhoTexto.normal,
    this.onboardingVisto = false,
  });

  /// Tamanho do texto escolhido em Ajustes (RF-36).
  final TamanhoTexto tamanhoTexto;

  /// A apresentação já foi vista ou pulada (RF-37).
  final bool onboardingVisto;

  @override
  List<Object?> get props => [tamanhoTexto, onboardingVisto];
}

/// Tamanho de texto e onboarding, acima do `MaterialApp` (SDD 7.2).
///
/// Muda a tela na hora e grava em seguida; se a gravação falhar, a
/// escolha vale até fechar o app.
class PreferenciasCubit extends Cubit<PreferenciasState> {
  /// Cria o cubit já com as preferências lidas na abertura.
  new(
    this._obter,
    this._salvar, [
    super.initialState = const PreferenciasState(),
  ]);

  final ObterPreferencias _obter;
  final SalvarPreferencias _salvar;

  /// Lê as preferências guardadas; sem leitura, fica com o padrão.
  Future<void> carregar() async {
    final r = await _obter();
    if (isClosed) return;
    if (r case Sucesso(:final valor)) {
      emit(
        PreferenciasState(
          tamanhoTexto: valor.tamanhoTexto,
          onboardingVisto: valor.onboardingVisto,
        ),
      );
    }
  }

  /// Troca o tamanho do texto (RF-36).
  Future<void> tamanho(TamanhoTexto tamanho) async {
    emit(
      PreferenciasState(
        tamanhoTexto: tamanho,
        onboardingVisto: state.onboardingVisto,
      ),
    );
    await _salvar(tamanhoTexto: tamanho);
  }

  /// Marca a apresentação como vista (RF-37).
  Future<void> concluirOnboarding() async {
    emit(
      PreferenciasState(
        tamanhoTexto: state.tamanhoTexto,
        onboardingVisto: true,
      ),
    );
    await _salvar(onboardingVisto: true);
  }
}

/// Avisa o `go_router` quando a flag de onboarding muda.
final class OnboardingListenable extends ChangeNotifier {
  /// Escuta o [cubit] até o [dispose].
  new(PreferenciasCubit cubit) {
    _assinatura = cubit.stream
        .map((s) => s.onboardingVisto)
        .distinct()
        .listen((_) => notifyListeners());
  }

  late final StreamSubscription<bool> _assinatura;

  @override
  void dispose() {
    unawaited(_assinatura.cancel());
    super.dispose();
  }
}
