import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:vaquinha_facil/app/app.dart';
import 'package:vaquinha_facil/app/di.dart';
import 'package:vaquinha_facil/app/router.dart';
import 'package:vaquinha_facil/core/database/app_database.dart';
import 'package:vaquinha_facil/features/configuracoes/domain/repositories/backup_repository.dart';
import 'package:vaquinha_facil/features/configuracoes/presentation/cubit/preferencias_cubit.dart';

import '../test/helpers/fakes.dart';

/// Jornadas principais no aparelho, com o banco SQLite real (SDD 11).
///
/// WhatsApp e agenda são dublês: o teste não pode sair do app.
void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  late CobrancaGatewayFalso whatsapp;
  late ContatosGatewayFalso agenda;

  setUp(() async {
    whatsapp = CobrancaGatewayFalso();
    agenda = ContatosGatewayFalso(
      contato: (
        nome: 'Ana Lima',
        telefones: [(numero: '11912345678', celular: true)],
      ),
      acesso: true,
    );
    final prefs = SharedPreferencesAsync();
    await prefs.clear();
    await configurarDependencias(
      clock: relogio(),
      banco: () => AppDatabase(NativeDatabase.memory()),
      preferencias: prefs,
      cobranca: whatsapp,
      contatos: agenda,
    );
  });
  tearDown(getIt.reset);

  Future<void> abrirApp(WidgetTester tester) async {
    final preferencias = PreferenciasCubit(getIt(), getIt());
    await preferencias.carregar();
    final router = criarRouter(
      onboardingVisto: () => preferencias.state.onboardingVisto,
      atualizar: OnboardingListenable(preferencias),
    );
    await tester.pumpWidget(
      VaquinhaFacilComPreferencias(preferencias: preferencias, router: router),
    );
    await tester.pumpAndSettle();
  }

  /// Espera o alvo aparecer (no aparelho, o banco responde depois do quadro),
  /// rola só se ele não estiver na tela e toca.
  Future<void> tocar(WidgetTester tester, String texto) async {
    final alvo = find.text(texto);
    for (var i = 0; i < 50 && alvo.evaluate().isEmpty; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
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
    expect(find.text('1 de 3'), findsOneWidget);
    await tocar(tester, 'Pular');

    // HU-01: criar a vaquinha só com o título.
    await tocar(tester, 'Criar minha primeira vaquinha');
    await tester.enterText(find.byType(TextField).first, 'Oferta da igreja');
    await tocar(tester, 'Salvar vaquinha');
    expect(find.text('Vaquinha salva.'), findsOneWidget);

    // HU-03: duas pessoas, uma digitada e outra da agenda.
    await tocar(tester, 'Oferta da igreja');
    await tocar(tester, 'Adicionar participante');
    await tester.enterText(find.byType(TextField).at(0), 'Maria Souza');
    await tester.enterText(find.byType(TextField).at(1), '11987654321');
    await tocar(tester, 'Salvar participante');
    await tocar(tester, 'Adicionar participante');
    await tocar(tester, 'Escolher da agenda');
    await tocar(tester, 'Salvar participante');
    expect(find.text('Falta pagar (2)'), findsOneWidget);

    // HU-04: marcar como pago.
    await tocar(tester, 'Marcar como pago');
    await tocar(tester, 'Confirmar pagamento');
    expect(find.text('Falta pagar (1)'), findsOneWidget);
    expect(find.text('Já pagaram (1)'), findsOneWidget);

    // HU-08: cobrar quem falta.
    await tocar(tester, 'Cobrar');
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
    expect(find.text('Rifa da escola'), findsOneWidget);
  });
}
