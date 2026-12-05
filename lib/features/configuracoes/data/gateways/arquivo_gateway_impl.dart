import 'dart:convert';
import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:share_plus/share_plus.dart';
import 'package:vaquinha_facil/features/configuracoes/domain/gateways/arquivo_gateway.dart';

/// Oferece o arquivo pela folha de compartilhamento; falso se fechou.
typedef OferecerArquivo = Future<bool> Function(String nome, List<int> bytes);

/// Abre o seletor de arquivos; `null` se a pessoa desistiu.
typedef EscolherArquivo = Future<({String nome, List<int> bytes})?> Function();

Future<bool> _oferecerPadrao(String nome, List<int> bytes) async {
  final r = await SharePlus.instance.share(
    ShareParams(
      files: [
        XFile.fromData(
          Uint8List.fromList(bytes),
          mimeType: 'application/json',
          name: nome,
        ),
      ],
      fileNameOverrides: [nome],
    ),
  );
  return r.status != ShareResultStatus.dismissed;
}

Future<({String nome, List<int> bytes})?> _escolherPadrao() async {
  final f = await FilePicker.pickFile(
    type: FileType.custom,
    allowedExtensions: const ['json'],
  );
  if (f == null) return null;
  return (nome: f.name, bytes: await f.readAsBytes());
}

/// Salva pelo `share_plus` e abre pelo `file_picker` (SDD 8, RF-35).
final class ArquivoGatewayImpl implements ArquivoGateway {
  /// Cria o gateway; os parâmetros trocam a plataforma nos testes.
  const new({
    this._oferecer = _oferecerPadrao,
    this._escolher = _escolherPadrao,
  });

  final OferecerArquivo _oferecer;
  final EscolherArquivo _escolher;

  @override
  Future<bool> salvar(String nome, String conteudo) =>
      _oferecer(nome, utf8.encode(conteudo));

  @override
  Future<ArquivoLido?> abrir() async {
    final f = await _escolher();
    if (f == null) return null;
    // Bytes que não são UTF-8 viram um texto que a validação recusa.
    return (nome: f.nome, conteudo: utf8.decode(f.bytes, allowMalformed: true));
  }
}
