# Vaquinha Fácil

App Android (Flutter) para organizar vaquinhas com cobrança semanal: cadastro de vaquinhas e participantes, registro de pagamentos, relatório de quem já pagou e de quem falta pagar em cada semana, e cobrança pelo WhatsApp. Tudo funciona offline, com os dados guardados só no aparelho.

## Documentação

| Documento | Conteúdo |
| --- | --- |
| [Requisitos](docs/requisitos.md) | Requisitos funcionais e não funcionais, regras de negócio, histórias de usuário com critérios de aceite, modelo conceitual de dados |
| [Design (UX/UI)](docs/design.md) | Princípios para usuários mais velhos, mapa de telas, jornadas, design system, wireframes, microcopy, acessibilidade, handoff para Flutter |
| [SDD](docs/sdd.md) | Arquitetura (Clean Architecture + Bloc), domínio, banco local (Drift/SQLite), apresentação, integrações, testes, CI/CD, plano de implementação |

## Stack

Flutter · Dart 3 · flutter_bloc · Drift (SQLite) · go_router · get_it · Android 8.0+

## Como rodar

Requer Flutter 3.50 (stable) e Android SDK. O projeto tem dois flavors: `dev` (`com.mmn_slt.vaquinha_facil.dev`, padrão) e `prod` (`com.mmn_slt.vaquinha_facil`).

```bash
flutter pub get                       # também gera os textos de lib/l10n/gen
flutter run --flavor dev              # ou só flutter run
flutter analyze
tool/gerar_teste_cobertura.sh         # inclui na cobertura os arquivos sem teste
flutter test --coverage
tool/check_coverage.sh                # mínimo de 80% em domain, data e core
flutter build apk --flavor dev --debug
```

Goldens dos componentes ficam em `test/shared/ui/goldens/`; depois de mudar um componente de propósito, regenere com `flutter test --update-goldens`.
