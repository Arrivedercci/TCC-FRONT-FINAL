import 'dart:convert';
import 'dart:io';

import '../../core/cliente_http.dart';
import '../../core/erros.dart';
import '../../core/resultado.dart';

/// Converte o que pode dar errado numa chamada HTTP em ErroDeAplicacao.
///
/// Os dois repositorios precisam exatamente do mesmo tratamento; deixar isso
/// duplicado seria convidar os dois a divergirem na primeira correcao.
Future<Resultado<T>> chamarApi<T>(
  Future<RespostaHttp> Function() chamada,
  T Function(Object? corpo) interpretar,
) async {
  try {
    final resposta = await chamada();
    if (!resposta.deuCerto) {
      return Falha(ErroDoServidor(resposta.status, _detalhe(resposta.corpo)));
    }
    return Sucesso(interpretar(jsonDecode(resposta.corpo)));
  } on SocketException {
    return const Falha(SemConexao());
  } on HttpException {
    return const Falha(SemConexao());
  } on FormatException catch (e) {
    return Falha(RespostaInesperada(e.message));
  } on TypeError {
    // Campo com tipo diferente do combinado: tambem e contrato divergente.
    return const Falha(RespostaInesperada('campo com tipo inesperado'));
  }
}

/// O backend responde erro em ProblemDetail (RFC 7807), onde a mensagem util
/// esta em `detail`.
String? _detalhe(String corpo) {
  try {
    final json = jsonDecode(corpo);
    if (json is Map<String, Object?>) return json['detail'] as String?;
  } on FormatException {
    return null;
  }
  return null;
}
