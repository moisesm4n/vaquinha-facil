import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vaquinha_facil/app/theme/app_tokens.dart';
import 'package:vaquinha_facil/features/configuracoes/domain/entities/tamanho_texto.dart';

import 'pump_app.dart';

/// Gera o golden de [nome] em texto Normal e Muito grande (SDD 7.4).
///
/// "Muito grande" usa o sistema em 200% (2,6 vezes o base) em 320 dp de
/// largura; qualquer estouro de layout falha o teste (RNF-04).
void testGolden(String nome, Widget Function() construir) {
  final casos = [
    ('normal', TamanhoTexto.normal, 1.0),
    ('muito_grande', TamanhoTexto.muitoGrande, 2.0),
  ];
  for (final (sufixo, tamanho, sistema) in casos) {
    testWidgets('golden $nome em texto $sufixo', (tester) async {
      final chave = GlobalKey();
      Future<void> montar(double altura) => tester.pumpComTema(
        SingleChildScrollView(
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.md),
            child: KeyedSubtree(key: chave, child: construir()),
          ),
        ),
        tamanho: tamanho,
        escalaSistema: sistema,
        tela: Size(larguraMinima, altura),
      );

      await montar(8000);
      final altura = tester.getSize(find.byKey(chave)).height;
      await montar(altura + 2 * AppSpacing.md);
      await expectLater(
        find.byType(Scaffold).first,
        matchesGoldenFile('goldens/${nome}_$sufixo.png'),
      );
    });
  }
}
