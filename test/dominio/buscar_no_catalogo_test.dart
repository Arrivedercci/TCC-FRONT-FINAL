import 'package:flutter_test/flutter_test.dart';
import 'package:mercador_app/core/erros.dart';
import 'package:mercador_app/core/resultado.dart';
import 'package:mercador_app/dominio/casos_de_uso/buscar_no_catalogo.dart';
import 'package:mercador_app/dominio/entidades/classe_de_produto.dart';
import 'package:mercador_app/dominio/entidades/produto.dart';
import 'package:mercador_app/dominio/repositorios/repositorio_de_classes.dart';
import 'package:mercador_app/dominio/repositorios/repositorio_de_produtos.dart';

const _betania = Produto(gtin: 1, descricao: 'LEITE BETANIA 1L');
const _itambe = Produto(gtin: 2, descricao: 'LEITE ITAMBE 1L');

/// A manteiga Aviacao em lata: GTIN real do catalogo, EXCLUIDO da classe por
/// patamar de preco distinto (regra da ADR-014). E o caso que prova por que a
/// busca nao pode devolver so classes.
const _aviacao = Produto(
  gtin: 7896331100051,
  descricao: 'MANTEIGA AVIACAO LATA 200G',
);

const _classeDoLeite = ClasseDeProduto(
  slug: 'leite-uht-integral-1l',
  rotulo: 'Leite UHT integral 1 L',
  membros: [
    MarcaDaClasse(gtin: 1, marca: 'BETANIA'),
    MarcaDaClasse(gtin: 2, marca: 'ITAMBE'),
  ],
);

/// A classe que ficou sem membro em 10/11, porque saiu da cesta e nenhum dos
/// seus GTINs tem observacao (classe-de-produto.md 7.1).
const _semMembro = ClasseDeProduto(
  slug: 'farinha-mandioca-1kg',
  rotulo: 'Farinha de mandioca 1 kg',
  membros: [],
);

class _Classes implements RepositorioDeClasses {
  _Classes(this._resposta);

  final Resultado<List<ClasseDeProduto>> _resposta;
  int chamadas = 0;

  @override
  Future<Resultado<List<ClasseDeProduto>>> buscarPorTermo(String termo) async {
    chamadas++;
    return _resposta;
  }
}

class _Produtos implements RepositorioDeProdutos {
  _Produtos(this._resposta);

  final Resultado<List<Produto>> _resposta;
  int chamadas = 0;

  @override
  Future<Resultado<List<Produto>>> buscarPorTermo(String termo) async {
    chamadas++;
    return _resposta;
  }
}

void main() {
  group('BuscarNoCatalogo', () {
    test('termo curto nao chega a nenhum dos dois repositorios', () async {
      final classes = _Classes(const Sucesso([]));
      final produtos = _Produtos(const Sucesso([]));

      final resultado = await BuscarNoCatalogo(produtos, classes)('l');

      expect(
        (resultado as Falha<ResultadoDaBusca>).erro,
        isA<EntradaInvalida>(),
      );
      expect(classes.chamadas, 0);
      expect(produtos.chamadas, 0);
    });

    test('o produto que e membro de uma classe devolvida nao aparece solto',
        () async {
      final resultado = await BuscarNoCatalogo(
        _Produtos(const Sucesso([_betania, _itambe])),
        _Classes(const Sucesso([_classeDoLeite])),
      )('leite');

      final busca = (resultado as Sucesso<ResultadoDaBusca>).valor;

      // Esta e a parte da especificacao que vale: ali ele e uma marca, e
      // aparece como membro da classe, nao como resultado separado.
      expect(busca.classes, [_classeDoLeite]);
      expect(busca.avulsos, isEmpty);
    });

    test('o produto SEM classe continua alcancavel', () async {
      final resultado = await BuscarNoCatalogo(
        _Produtos(const Sucesso([_aviacao])),
        _Classes(const Sucesso([])),
      )('manteiga');

      final busca = (resultado as Sucesso<ResultadoDaBusca>).valor;

      // A exclusao da Aviacao foi decisao sobre SUBSTITUIBILIDADE, nao sobre o
      // produto existir: quem quiser a lata continua podendo comprar. Devolver
      // so classes a tornaria inalcancavel no app.
      expect(busca.avulsos, [_aviacao]);
      expect(busca.classes, isEmpty);
    });

    test('classe sem membro e descartada antes de chegar a tela', () async {
      final resultado = await BuscarNoCatalogo(
        _Produtos(const Sucesso([])),
        _Classes(const Sucesso([_semMembro, _classeDoLeite])),
      )('farinha');

      final busca = (resultado as Sucesso<ResultadoDaBusca>).valor;

      // O servidor ja filtra (CatalogoReader.buscar), e o app filtra de novo:
      // adicionar uma classe de zero marcas e uma escolha que so pode dar 400,
      // e cada filtro custa uma linha.
      expect(busca.classes, [_classeDoLeite]);
    });

    test('classes fora do ar degrada a busca, nao a quebra', () async {
      final resultado = await BuscarNoCatalogo(
        _Produtos(const Sucesso([_aviacao])),
        _Classes(const Falha(SemConexao())),
      )('manteiga');

      final busca = (resultado as Sucesso<ResultadoDaBusca>).valor;

      // App degradado e melhor que app quebrado: mostrar erro por causa de um
      // recurso que o usuario talvez nem va usar tiraria dele a busca que
      // sempre funcionou.
      expect(busca.avulsos, [_aviacao]);
      expect(busca.classes, isEmpty);
    });

    test('produtos fora do ar ainda devolve as classes', () async {
      final resultado = await BuscarNoCatalogo(
        _Produtos(const Falha(SemConexao())),
        _Classes(const Sucesso([_classeDoLeite])),
      )('leite');

      final busca = (resultado as Sucesso<ResultadoDaBusca>).valor;

      expect(busca.classes, [_classeDoLeite]);
      expect(busca.avulsos, isEmpty);
    });

    test('so quando as DUAS falham e que ha erro a mostrar', () async {
      final resultado = await BuscarNoCatalogo(
        _Produtos(const Falha(SemConexao())),
        _Classes(const Falha(SemConexao())),
      )('leite');

      // E o erro da busca de produtos, que e a mais antiga e a que o usuario
      // reconhece.
      expect((resultado as Falha<ResultadoDaBusca>).erro, isA<SemConexao>());
    });

    test('as duas consultas partem juntas', () async {
      final classes = _Classes(const Sucesso([]));
      final produtos = _Produtos(const Sucesso([]));

      await BuscarNoCatalogo(produtos, classes)('leite');

      // Encadear as duas dobraria a latencia percebida a cada tecla.
      expect(classes.chamadas, 1);
      expect(produtos.chamadas, 1);
    });
  });
}
