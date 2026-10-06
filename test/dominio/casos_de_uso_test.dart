import 'package:flutter_test/flutter_test.dart';
import 'package:mercador_app/core/erros.dart';
import 'package:mercador_app/core/resultado.dart';
import 'package:mercador_app/dominio/casos_de_uso/buscar_produtos.dart';
import 'package:mercador_app/dominio/casos_de_uso/recomendar_mercados.dart';
import 'package:mercador_app/dominio/entidades/lista_de_compras.dart';
import 'package:mercador_app/dominio/entidades/localizacao.dart';
import 'package:mercador_app/dominio/entidades/pedido_de_recomendacao.dart';
import 'package:mercador_app/dominio/entidades/produto.dart';
import 'package:mercador_app/dominio/entidades/recomendacao.dart';
import 'package:mercador_app/dominio/repositorios/repositorio_de_produtos.dart';
import 'package:mercador_app/dominio/repositorios/repositorio_de_recomendacoes.dart';

/// Dubles escritos a mao. Nenhum framework de mock e necessario porque os
/// contratos tem um metodo cada — e isso e consequencia de terem sido
/// declarados pelo dominio, pelo que ele precisa, e nao pelo que o servidor
/// oferece.
class _ProdutosFalsos implements RepositorioDeProdutos {
  int chamadas = 0;

  @override
  Future<Resultado<List<Produto>>> buscarPorTermo(String termo) async {
    chamadas++;
    return const Sucesso([Produto(gtin: 1, descricao: 'qualquer')]);
  }
}

class _RecomendacoesFalsas implements RepositorioDeRecomendacoes {
  int chamadas = 0;

  @override
  Future<Resultado<Recomendacao>> recomendar(PedidoDeRecomendacao pedido) async {
    chamadas++;
    return const Sucesso(
      Recomendacao(
        situacao: SituacaoDaRecomendacao.ok,
        estrategia: 'SAW',
        pesos: Pesos(preco: 0.5, distancia: 0.2, completude: 0.3),
        candidatosEncontrados: 0,
        eliminadosPeloPiso: 0,
        mercados: [],
      ),
    );
  }
}

const _origem = Coordenada(latitude: -12.95, longitude: -38.44);

void main() {
  group('BuscarProdutos', () {
    test('termo curto nao chega ao repositorio', () async {
      final repositorio = _ProdutosFalsos();
      final resultado = await BuscarProdutos(repositorio)('l');

      expect(resultado, isA<Falha<List<Produto>>>());
      expect((resultado as Falha<List<Produto>>).erro, isA<EntradaInvalida>());
      expect(repositorio.chamadas, 0, reason: 'nao deve ir a rede a toa');
    });

    test('espaco em volta nao conta como caractere', () async {
      final repositorio = _ProdutosFalsos();
      await BuscarProdutos(repositorio)('  l  ');

      expect(repositorio.chamadas, 0);
    });

    test('termo valido chega ao repositorio', () async {
      final repositorio = _ProdutosFalsos();
      final resultado = await BuscarProdutos(repositorio)('leite');

      expect(resultado, isA<Sucesso<List<Produto>>>());
      expect(repositorio.chamadas, 1);
    });
  });

  group('RecomendarMercados', () {
    final pedidoVazio = PedidoDeRecomendacao(
      lista: const ListaDeCompras.vazia(),
      origem: _origem,
      raioKm: 3,
    );

    test('lista vazia e recusada antes da rede', () async {
      final repositorio = _RecomendacoesFalsas();
      final resultado = await RecomendarMercados(repositorio)(pedidoVazio);

      expect((resultado as Falha<Recomendacao>).erro, isA<EntradaInvalida>());
      expect(repositorio.chamadas, 0);
    });

    test('raio nao positivo e recusado', () async {
      final repositorio = _RecomendacoesFalsas();
      final resultado = await RecomendarMercados(repositorio)(
        PedidoDeRecomendacao(
          lista: const ListaDeCompras.vazia()
              .adicionar(const Produto(gtin: 1, descricao: 'x')),
          origem: _origem,
          raioKm: 0,
        ),
      );

      expect((resultado as Falha<Recomendacao>).erro, isA<EntradaInvalida>());
      expect(repositorio.chamadas, 0);
    });
  });
}
