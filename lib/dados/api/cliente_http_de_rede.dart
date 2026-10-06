import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;

import '../../core/cliente_http.dart';
import 'configuracao_da_api.dart';

/// Unico lugar do app que importa `package:http`.
class ClienteHttpDeRede implements ClienteHttp {
  ClienteHttpDeRede({
    required ConfiguracaoDaApi configuracao,
    http.Client? cliente,
  })  : _configuracao = configuracao,
        _cliente = cliente ?? http.Client();

  final ConfiguracaoDaApi _configuracao;
  final http.Client _cliente;

  @override
  Future<RespostaHttp> obter(
    String caminho, {
    Map<String, String>? parametros,
  }) =>
      _executar(
        () => _cliente.get(
          _configuracao.caminho(caminho, parametros ?? const {}),
          headers: const {'Accept': 'application/json'},
        ),
      );

  @override
  Future<RespostaHttp> publicar(String caminho, {required Object corpo}) =>
      _executar(
        () => _cliente.post(
          _configuracao.caminho(caminho),
          headers: const {
            'Accept': 'application/json',
            'Content-Type': 'application/json; charset=utf-8',
          },
          body: jsonEncode(corpo),
        ),
      );

  /// Um ponto so aplica o tempo limite e converte falha de transporte em
  /// SocketException. O que cada falha significa para o usuario e decidido no
  /// repositorio, nao aqui: este objeto so sabe de bytes.
  Future<RespostaHttp> _executar(Future<http.Response> Function() chamada) async {
    final resposta = await chamada().timeout(
      _configuracao.tempoLimite,
      onTimeout: () => throw const SocketException('tempo limite'),
    );
    return RespostaHttp(
      status: resposta.statusCode,
      // utf8.decode e explicito porque o http so acerta o charset quando o
      // servidor o declara. Sem isto, "Feijão" volta quebrado.
      corpo: utf8.decode(resposta.bodyBytes),
    );
  }

  void fechar() => _cliente.close();
}
