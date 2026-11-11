import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:mercador_app/core/cliente_http.dart';
import 'package:mercador_app/core/erros.dart';
import 'package:mercador_app/core/resultado.dart';
import 'package:mercador_app/dados/repositorios/repositorio_de_produtos_http.dart';
import 'package:mercador_app/dominio/entidades/produto.dart';

/// Duble do transporte: devolve o que o teste mandar, ou explode como a rede
/// explodiria. Nada aqui sabe de Flutter nem abre socket.
class _HttpFalso implements ClienteHttp {
  _HttpFalso({this.resposta, this.excecao});

  final RespostaHttp? resposta;
  final Object? excecao;

  @override
  Future<RespostaHttp> obter(
    String caminho, {
    Map<String, String>? parametros,
  }) async {
    if (excecao != null) throw excecao!;
    return resposta!;
  }

  @override
  Future<RespostaHttp> publicar(String caminho, {required Object corpo}) async {
    if (excecao != null) throw excecao!;
    return resposta!;
  }
}

void main() {
  test('resposta boa vira lista de produtos', () async {
    final repositorio = RepositorioDeProdutosHttp(
      _HttpFalso(
        resposta: const RespostaHttp(
          status: 200,
          corpo: '[{"gtin":"7898403782387","descricao":"LEITE UHT 1L",'
              '"marca":"Betania","unidadeMedida":"L","quantidadeEmbalagem":1.0}]',
        ),
      ),
    );

    final resultado = await repositorio.buscarPorTermo('leite');

    expect(resultado, isA<Sucesso<List<Produto>>>());
    expect((resultado as Sucesso<List<Produto>>).valor.single.gtin,
        7898403782387,);
  });

  test('socket fechado vira SemConexao, nao excecao solta', () async {
    final repositorio = RepositorioDeProdutosHttp(
      _HttpFalso(excecao: const SocketException('recusado')),
    );

    final resultado = await repositorio.buscarPorTermo('leite');

    expect((resultado as Falha<List<Produto>>).erro, isA<SemConexao>());
  });

  test('erro do servidor preserva o detalhe do ProblemDetail', () async {
    final repositorio = RepositorioDeProdutosHttp(
      _HttpFalso(
        resposta: const RespostaHttp(
          status: 400,
          corpo: '{"title":"Requisicao invalida","detail":"termo: nao pode ser vazio"}',
        ),
      ),
    );

    final resultado = await repositorio.buscarPorTermo('leite');
    final erro = (resultado as Falha<List<Produto>>).erro;

    expect(erro, isA<ErroDoServidor>());
    expect(erro.mensagem, contains('termo'));
  });

  test('corpo fora do contrato vira RespostaInesperada', () async {
    final repositorio = RepositorioDeProdutosHttp(
      _HttpFalso(
        resposta: const RespostaHttp(status: 200, corpo: '[{"sem":"gtin"}]'),
      ),
    );

    final resultado = await repositorio.buscarPorTermo('leite');

    expect((resultado as Falha<List<Produto>>).erro, isA<RespostaInesperada>());
  });
}
