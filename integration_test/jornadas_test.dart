import 'package:drift_flutter/drift_flutter.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:vaquinha_facil/app/di.dart';
import 'package:vaquinha_facil/app/inicializacao.dart';
import 'package:vaquinha_facil/core/database/app_database.dart';
import 'package:vaquinha_facil/features/configuracoes/domain/repositories/backup_repository.dart';

import '../test/helpers/fakes.dart';

/// Jornadas principais no aparelho, com o banco SQLite em arquivo (SDD 11).
///
/// Banco com nome próprio, para não tocar nos dados do app instalado.
/// WhatsApp e agenda são dublês: o teste não pode sair do app.
void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  late CobrancaGatewayFalso whatsapp;
  late ContatosGatewayFalso agenda;

  /// Configura como o app, com o banco em arquivo e os dublês.
  Future<void> configurar() => configurarDependencias(
    clock: relogio(),
    banco: () => AppDatabase(driftDatabase(name: 'vaquinha_facil_integracao')),
    preferencias: SharedPreferencesAsync(),
    cobranca: whatsapp,
    contatos: agenda,
  );

  setUp(() async {
    whatsapp = CobrancaGatewayFalso();
    agenda = ContatosGatewayFalso(
      contato: (
        nome: 'Ana Lima',
        telefones: [(numero: '11912345678', celular: true)],
      ),
      acesso: true,
    );
    await SharedPreferencesAsync().clear();
    await configurar();
    // O arquivo sobra da execução anterior: começa vazio.
    final db = getIt<AppDatabase>();
    await db.delete(db.vaquinhas).go();
  });
  tearDown(getIt.reset);

  Future<void> abrirApp(WidgetTester tester) async {
    await tester.pumpWidget(await montarApp());
    await tester.pumpAndSettle();
  }

  /// Diagnóstico para o log do CI: o que estava na tela sem o [texto].
  void mostrarTela(String texto) {
    final textos = find
        .byType(Text)
        .evaluate()
        .map((e) => (e.widget as Text).data);
    debugPrint('Na tela sem "$texto": ${textos.join(' | ')}');
  }

  /// Espera até [decimos] décimos de segundo o [alvo] aparecer: o banco em
  /// arquivo responde em outro isolate, e o `pumpAndSettle` termina antes.
  /// Sem ele, rola a lista para baixo e depois para cima: numa tela pequena,
  /// a linha fica fora da parte que a lista constrói.
  Future<void> procurar(
    WidgetTester tester,
    Finder alvo,
    String texto, {
    int decimos = 50,
  }) async {
    for (var i = 0; i < decimos && alvo.evaluate().isEmpty; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    final lista = find.byWidgetPredicate(
      (w) => w is Scrollable && w.axisDirection == AxisDirection.down,
    );
    for (final passo in const [-300.0, 300.0]) {
      for (var i = 0; i < 15 && alvo.evaluate().isEmpty; i++) {
        if (lista.evaluate().isEmpty) break;
        await tester.drag(lista.first, Offset(0, passo));
        await tester.pumpAndSettle();
      }
    }
    if (alvo.evaluate().isEmpty) mostrarTela(texto);
  }

  /// Espera até 10 s o [texto] aparecer, rolando se preciso.
  Future<void> aparece(WidgetTester tester, String texto) async {
    final alvo = find.text(texto);
    await procurar(tester, alvo, texto, decimos: 100);
    expect(alvo, findsOneWidget);
  }

  /// Procura o alvo, traz para a tela se ele estiver coberto e toca.
  Future<void> tocar(WidgetTester tester, String texto) async {
    final alvo = find.text(texto);
    await procurar(tester, alvo, texto);
    if (alvo.hitTestable().evaluate().isEmpty) {
      await tester.ensureVisible(alvo.last);
      await tester.pumpAndSettle();
    }
    await tester.tap(alvo.hitTestable().last);
    await tester.pumpAndSettle();
  }

  testWidgets('HU-01, HU-03, HU-04 e HU-08: da primeira abertura à cobrança', (
    tester,
  ) async {
    await abrirApp(tester);

    // RF-37: apresentação na primeira abertura.
    await aparece(tester, '1 de 3');
    await tocar(tester, 'Pular');

    // HU-01: criar a vaquinha só com o título.
    await tocar(tester, 'Criar minha primeira vaquinha');
    await tester.enterText(find.byType(TextField).first, 'Oferta da igreja');
    await tocar(tester, 'Salvar vaquinha');
    await aparece(tester, 'Vaquinha salva.');

    // HU-03: duas pessoas, uma digitada e outra da agenda.
    await tocar(tester, 'Oferta da igreja');
    await tocar(tester, 'Adicionar participante');
    await tester.enterText(find.byType(TextField).at(0), 'Maria Souza');
    await tester.enterText(find.byType(TextField).at(1), '11987654321');
    await tocar(tester, 'Salvar participante');
    await tocar(tester, 'Adicionar participante');
    await tocar(tester, 'Escolher da agenda');
    await tocar(tester, 'Salvar participante');
    await aparece(tester, 'Falta pagar (2)');

    // HU-04: marcar como pago.
    await tocar(tester, 'Marcar como pago');
    await tocar(tester, 'Confirmar pagamento');
    // O foco vai para a próxima pessoa e a lista rola: o cabeçalho
    // "Falta pagar" sai da tela, por isso a conferência é pela seção de baixo.
    await aparece(tester, 'Já pagaram (1)');
    await aparece(tester, 'Pago em 02/12/2026');
    expect(find.text('Marcar como pago'), findsOneWidget);

    // HU-08: cobrar quem falta.
    await tocar(tester, 'Cobrar');
    for (var i = 0; i < 100 && whatsapp.enviados.isEmpty; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(whatsapp.enviados.single.$2, startsWith('Olá, '));
  });

  testWidgets('a cópia de segurança vai e volta pelo banco real', (
    tester,
  ) async {
    await SharedPreferencesAsync().setBool('onboarding_visto', true);
    await abrirApp(tester);
    await tocar(tester, 'Criar minha primeira vaquinha');
    await tester.enterText(find.byType(TextField).first, 'Rifa da escola');
    await tocar(tester, 'Salvar vaquinha');

    final backup = getIt<BackupRepository>();
    final json = await backup.exportarJson(DateTime.utc(2026, 12, 2));
    expect(backup.ler(json).vaquinhas, 1);
    await backup.restaurarJson(json);
    await tester.pumpAndSettle();
    await aparece(tester, 'Rifa da escola');

    // Fecha o banco e abre de novo: a vaquinha continua no arquivo.
    await getIt.reset();
    await configurar();
    final db = getIt<AppDatabase>();
    expect(await db.select(db.vaquinhas).get(), hasLength(1));
  });
}
