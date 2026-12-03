/// Fonte única de "agora" do app.
///
/// Nenhum código chama `DateTime.now()` direto (SDD, seção 11): tudo recebe
/// um [Clock] injetado, o que permite testar "hoje" em qualquer data.
abstract interface class Clock {
  /// Instante atual no fuso do aparelho.
  DateTime now();
}

/// [Clock] de produção, ligado ao relógio do aparelho.
final class SystemClock implements Clock {
  /// Cria o relógio do sistema.
  const new();

  @override
  DateTime now() => DateTime.now();
}

/// [Clock] parado num instante, para testes.
final class FixedClock implements Clock {
  /// Cria um relógio que sempre devolve [instante].
  new(this.instante);

  /// Instante devolvido por [now]. Pode ser trocado para avançar o tempo.
  DateTime instante;

  @override
  DateTime now() => instante;
}
