import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// Regras de dependência do SDD, seção 4.
void main() {
  final arquivos = Directory('lib')
      .listSync(recursive: true)
      .whereType<File>()
      .where((f) => f.path.endsWith('.dart'))
      .map(
        (f) => (
          caminho: f.path.replaceAll(r'\', '/'),
          texto: f.readAsStringSync(),
        ),
      )
      .toList();

  Iterable<String> importacoes(String texto) => RegExp(
    r'''^(?:import|export)\s+['"]([^'"]+)['"]''',
    multiLine: true,
  ).allMatches(texto).map((m) => m.group(1)!);

  List<String> violacoes(
    bool Function(String caminho) arquivo,
    bool Function(String importacao) proibida,
  ) => [
    for (final a in arquivos.where((a) => arquivo(a.caminho)))
      for (final i in importacoes(a.texto).where(proibida))
        '${a.caminho} -> $i',
  ];

  test('domain não importa Flutter, Drift nem pacotes de plataforma', () {
    final permitidos = [
      'dart:',
      'package:vaquinha_facil/',
      'package:equatable/',
      'package:uuid/',
    ];
    expect(
      violacoes(
        (c) => c.contains('/domain/'),
        (i) => !permitidos.any(i.startsWith),
      ),
      isEmpty,
    );
  });

  test('domain não depende de Flutter nem por import indireto', () {
    final permitidos = [
      'dart:',
      'package:vaquinha_facil/',
      'package:equatable/',
      'package:uuid/',
    ];
    final porCaminho = {for (final a in arquivos) a.caminho: a.texto};
    String? local(String importacao) =>
        importacao.startsWith('package:vaquinha_facil/')
        ? 'lib/${importacao.substring('package:vaquinha_facil/'.length)}'
        : null;

    final erros = <String>[];
    for (final inicio in porCaminho.keys.where((c) => c.contains('/domain/'))) {
      final vistos = <String>{};
      final fila = [inicio];
      while (fila.isNotEmpty) {
        final atual = fila.removeLast();
        if (!vistos.add(atual)) continue;
        for (final i in importacoes(porCaminho[atual] ?? '')) {
          if (!permitidos.any(i.startsWith)) {
            erros.add('$inicio ... $atual -> $i');
          }
          if (local(i) case final c?) fila.add(c);
        }
      }
    }
    expect(erros, isEmpty);
  });

  test('domain não importa data nem presentation', () {
    expect(
      violacoes(
        (c) => c.contains('/domain/'),
        (i) => i.contains('/data/') || i.contains('/presentation/'),
      ),
      isEmpty,
    );
  });

  test('presentation nunca importa data', () {
    expect(
      violacoes(
        (c) => c.contains('/presentation/'),
        (i) => i.contains('/data/'),
      ),
      isEmpty,
    );
  });

  test('uma feature só usa outra pela camada domain', () {
    final feature = RegExp('lib/features/([^/]+)/');
    final importada = RegExp(
      'package:vaquinha_facil/features/([^/]+)/([^/]+)/',
    );
    final erros = <String>[];
    for (final a in arquivos) {
      final dona = feature.firstMatch(a.caminho)?.group(1);
      if (dona == null) continue;
      for (final i in importacoes(a.texto)) {
        final m = importada.firstMatch(i);
        if (m != null && m.group(1) != dona && m.group(2) != 'domain') {
          erros.add('${a.caminho} -> $i');
        }
      }
    }
    expect(erros, isEmpty);
  });

  test('só app/di.dart conhece implementações da camada data', () {
    expect(
      violacoes(
        (c) => !c.contains('/data/') && !c.endsWith('lib/app/di.dart'),
        (i) => i.contains('/data/'),
      ),
      isEmpty,
    );
  });

  test('core/database só é importado pela camada data e pelo di', () {
    expect(
      violacoes(
        (c) =>
            !c.contains('/data/') &&
            !c.contains('lib/core/database/') &&
            !c.endsWith('lib/app/di.dart'),
        (i) => i.contains('core/database/'),
      ),
      isEmpty,
    );
  });

  test('ninguém lê DateTime.now ou DateTime.timestamp fora do SystemClock', () {
    final chamadas = [
      for (final a in arquivos)
        if (!a.caminho.endsWith('lib/core/calendar/clock.dart') &&
            RegExp(r'DateTime\.(now|timestamp)\b').hasMatch(a.texto))
          a.caminho,
    ];
    expect(chamadas, isEmpty);
  });
}
