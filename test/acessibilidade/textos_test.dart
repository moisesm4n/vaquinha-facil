import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// Palavras proibidas do Design 7.3 (RNF-09) em todos os textos do app.
void main() {
  test('nenhum texto usa termo técnico proibido', () {
    final arb = jsonDecode(
      File('lib/l10n/app_pt.arb').readAsStringSync(),
    ) as Map<String, dynamic>;
    final proibidas = RegExp(
      r'inadimplente|deletar|per[íi]odo (n|\d)|recorr[êe]ncia|sincroniz',
      caseSensitive: false,
    );
    final achados = [
      for (final MapEntry(:key, :value) in arb.entries)
        if (!key.startsWith('@') && proibidas.hasMatch('$value'))
          '$key: $value',
    ];
    expect(achados, isEmpty);
  });
}
