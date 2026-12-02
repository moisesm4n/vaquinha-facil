#!/usr/bin/env bash
# Falha se domain, data e core ficarem abaixo da cobertura mínima (RNF-27, SDD 11).
# Uso: tool/check_coverage.sh [coverage/lcov.info] [mínimo em %]
set -euo pipefail

arquivo="${1:-coverage/lcov.info}"
minimo="${2:-80}"

awk -v minimo="$minimo" '
  /^SF:/ {
    f = substr($0, 4)
    conta = f ~ /lib\/(core|features\/[^\/]+\/(domain|data))\// && f !~ /\.g\.dart$/
  }
  conta && /^DA:/ {
    split(substr($0, 4), partes, ",")
    total++
    if (partes[2] > 0) cobertas++
  }
  END {
    if (total == 0) {
      print "Nenhuma linha de domain, data ou core para medir."
      exit 0
    }
    pct = 100 * cobertas / total
    printf "Cobertura de domain, data e core: %.1f%% (%d de %d linhas)\n", pct, cobertas, total
    if (pct < minimo) {
      printf "Abaixo do mínimo de %s%%.\n", minimo
      exit 1
    }
  }
' "$arquivo"
