import 'package:material_ui/material_ui.dart';
import 'package:vaquinha_facil/app/theme/app_tokens.dart';
import 'package:vaquinha_facil/core/calendar/calendar_date.dart';
import 'package:vaquinha_facil/l10n/gen/app_localizations.dart';
import 'package:vaquinha_facil/shared/ui/campo_formulario.dart';

/// Campo de data somente leitura que abre o calendário (Design 4.4).
///
/// Com [bloqueado], mostra o cadeado e o [aviso] no lugar da ajuda (RN-05).
class CampoData extends StatelessWidget {
  /// Cria o campo.
  const new({
    required this.rotulo,
    required this.valor,
    required this.primeiraData,
    required this.ultimaData,
    required this.onChanged,
    super.key,
    this.opcional = false,
    this.ajuda,
    this.erro,
    this.bloqueado = false,
    this.aviso,
  });

  /// Nome do campo.
  final String rotulo;

  /// Data escolhida; nula mostra "Escolher data".
  final CalendarDate? valor;

  /// Primeiro dia do calendário.
  final CalendarDate primeiraData;

  /// Último dia do calendário.
  final CalendarDate ultimaData;

  /// Nova data; `null` quando a pessoa toca em "Tirar data".
  final ValueChanged<CalendarDate?> onChanged;

  /// Acrescenta "(opcional)" e o botão "Tirar data".
  final bool opcional;

  /// Texto de ajuda abaixo do campo.
  final String? ajuda;

  /// Frase de correção.
  final String? erro;

  /// Campo travado (RN-05).
  final bool bloqueado;

  /// Explicação do bloqueio.
  final String? aviso;

  Future<void> _escolher(BuildContext context) async {
    final inicial = valor ?? ultimaData;
    final escolhida = await showDatePicker(
      context: context,
      initialDate: _limitar(inicial),
      firstDate: _paraDateTime(primeiraData),
      lastDate: _paraDateTime(ultimaData),
    );
    if (escolhida != null) onChanged(CalendarDate.fromDateTime(escolhida));
  }

  DateTime _limitar(CalendarDate data) {
    if (data.isBefore(primeiraData)) return _paraDateTime(primeiraData);
    if (data.isAfter(ultimaData)) return _paraDateTime(ultimaData);
    return _paraDateTime(data);
  }

  static DateTime _paraDateTime(CalendarDate d) =>
      DateTime(d.ano, d.mes, d.dia);

  @override
  Widget build(BuildContext context) {
    final textos = AppLocalizations.of(context);
    final tema = Theme.of(context);
    final nome = opcional ? textos.campoOpcional(rotulo) : rotulo;
    final texto = valor?.ddMmAaaa ?? textos.escolherData;
    final ajuda = bloqueado ? aviso : this.ajuda;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ExcludeSemantics(child: Text(nome, style: tema.textTheme.labelMedium)),
        const SizedBox(height: AppSpacing.sm),
        Semantics(
          button: !bloqueado,
          label: '$nome, $texto',
          excludeSemantics: true,
          child: InkWell(
            onTap: bloqueado ? null : () => _escolher(context),
            borderRadius: BorderRadius.circular(AppRadius.control),
            child: InputDecorator(
              decoration: InputDecoration(
                enabled: !bloqueado,
                helperText: ajuda,
                error: erro == null
                    ? null
                    : MensagemErroCampo(erro!, textos.campoErro(erro!)),
                suffixIcon: Icon(
                  bloqueado ? Icons.lock_rounded : Icons.calendar_month_rounded,
                ),
              ),
              child: Text(texto, style: tema.textTheme.bodyLarge),
            ),
          ),
        ),
        if (opcional && valor != null && !bloqueado)
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: TextButton(
              onPressed: () => onChanged(null),
              child: Text(textos.tirarData),
            ),
          ),
      ],
    );
  }
}
