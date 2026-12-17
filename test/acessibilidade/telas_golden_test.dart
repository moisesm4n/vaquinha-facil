import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vaquinha_facil/app/router.dart';
import 'package:vaquinha_facil/core/calendar/calendar_date.dart';
import 'package:vaquinha_facil/core/money/money.dart';
import 'package:vaquinha_facil/features/configuracoes/domain/entities/tamanho_texto.dart';

import '../helpers/di_falso.dart';
import '../helpers/fakes.dart';

/// Golden de cada tela em claro e escuro, Normal e Muito grande (Design 7.3).
void main() {
  late BancoFalso banco;

  setUp(() async {
    banco = await configurarComFakes()
      ..semear(
        v: [
          vaquinhaDeTeste(
            recorrencia: CalendarDate(2026, 11, 23),
            valor: const Money(1000),
            pix: 'lucia@email.com',
          ),
        ],
        p: [
          participanteDeTeste(),
          participanteDeTeste(id: 'p2', nome: 'João Lima', fone: '11912345678'),
        ],
        // João pagou as semanas 1 e 2 de uma vez (RN-21).
        g: [
          pagamentoDeTeste(
            participanteId: 'p2',
            numero: null,
            valor: const Money(2000),
          ),
        ],
      );
  });
  tearDown(() => banco.fechar());

  const telas = {
    'inicio': '/',
    'vaquinha_form': '/vaquinhas/v1/editar',
    'detalhe': '/vaquinhas/v1',
    'participante_form': '/vaquinhas/v1/participantes/novo',
    'historico': '/vaquinhas/v1/participantes/p1',
    'cobrar_todos': '/vaquinhas/v1/cobrar',
    'relatorios': '/relatorios',
    'relatorio_geral': '/vaquinhas/v1/relatorio',
    'mensagem': '/vaquinhas/v1/mensagem',
    'ajustes': '/ajustes',
    'onboarding': '/boas-vindas',
  };

  for (final MapEntry(key: nome, value: local) in telas.entries) {
    for (final (brilho, tema) in [
      (Brightness.light, 'claro'),
      (Brightness.dark, 'escuro'),
    ]) {
      for (final (tamanho, sistema, texto) in [
        (TamanhoTexto.normal, 1.0, 'normal'),
        (TamanhoTexto.muitoGrande, 2.0, 'muito_grande'),
      ]) {
        testWidgets('golden $nome $tema $texto', (tester) async {
          tester.view
            ..physicalSize = const Size(360, 800)
            ..devicePixelRatio = 1;
          tester.platformDispatcher
            ..platformBrightnessTestValue = brilho
            ..textScaleFactorTestValue = sistema;
          addTearDown(() {
            tester.view.reset();
            tester.platformDispatcher
              ..clearPlatformBrightnessTestValue()
              ..clearTextScaleFactorTestValue();
          });
          final router = criarRouter(
            onboardingVisto: () => true,
            localInicial: local,
          );
          addTearDown(router.dispose);
          await tester.pumpWidget(appDeTeste(router, tamanho: tamanho));
          await tester.pumpAndSettle();
          await expectLater(
            find.byType(MaterialApp),
            matchesGoldenFile('goldens/${nome}_${tema}_$texto.png'),
          );
        });
      }
    }
  }
}
