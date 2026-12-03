#!/usr/bin/env bash
# Gera test/cobertura_test.dart importando todo arquivo de core, domain e data.
# Sem isso, um arquivo sem nenhum teste ficaria fora do lcov e da cobertura mínima.
set -euo pipefail

saida="test/cobertura_test.dart"
{
  echo "// Gerado por tool/gerar_teste_cobertura.sh; não editar."
  echo "// ignore_for_file: unused_import, directives_ordering"
  find lib/core lib/features -type f -name '*.dart' ! -name '*.g.dart' 2>/dev/null \
    | grep -E '^lib/(core|features/[^/]+/(domain|data))/' \
    | sort \
    | sed -E "s#^lib/(.*)#import 'package:vaquinha_facil/\1';#"
  echo "import 'package:flutter_test/flutter_test.dart';"
  echo
  echo "void main() {"
  echo "  test('carrega core, domain e data para a cobertura', () {});"
  echo "}"
} > "$saida"
dart format "$saida" >/dev/null
echo "Gerado $saida"
