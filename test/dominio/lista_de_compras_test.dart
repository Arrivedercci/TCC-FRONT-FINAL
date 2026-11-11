import 'package:flutter_test/flutter_test.dart';
import 'package:mercador_app/dominio/entidades/chave_da_lista.dart';
import 'package:mercador_app/dominio/entidades/classe_de_produto.dart';
import 'package:mercador_app/dominio/entidades/lista_de_compras.dart';
import 'package:mercador_app/dominio/entidades/produto.dart';

const leite = Produto(
  gtin: 7898403782387,
  descricao: 'LEITE UHT INTEGRAL BETANIA 1L',
  marca: 'Betânia',
  unidadeMedida: 'L',
  quantidadeEmbalagem: 1,
);

const cafe = Produto(
  gtin: 7891021006071,
  descricao: 'CAFE MELITTA TRADICIONAL 250G',
  marca: 'Melitta',
);

/// A classe do leite com tres marcas, como o censo de 10/11 a devolve.
const classeDoLeite = ClasseDeProduto(
  slug: 'leite-uht-integral-1l',
  rotulo: 'Leite UHT integral 1 L',
  unidadeMedida: 'L',
  quantidadeEmbalagem: 1,
  membros: [
    MarcaDaClasse(gtin: 7898403782387, marca: 'BETANIA'),
    MarcaDaClasse(gtin: 7898215152330, marca: 'ITAMBE'),
    MarcaDaClasse(gtin: 7891097200014, marca: 'PIRACANJUBA'),
  ],
);

void main() {
  group('ListaDeCompras, modo SKU', () {
    test('adicionar o mesmo GTIN soma a quantidade em vez de duplicar a linha',
        () {
      final lista = const ListaDeCompras.vazia()
          .adicionar(leite, quantidade: 4)
          .adicionar(leite, quantidade: 2);

      // Duas linhas do mesmo produto fariam o servidor contar dois itens
      // distintos, e a completude sairia errada.
      expect(lista.quantidadeDeProdutos, 1);
      expect(lista.itens.single.quantidade, 6);
    });

    test('quantidade zero remove o item', () {
      final lista = const ListaDeCompras.vazia()
          .adicionar(leite)
          .alterarQuantidade('${leite.gtin}', 0);

      expect(lista.estaVazia, isTrue);
    });

    test('a lista original nao muda quando se deriva outra', () {
      final original = const ListaDeCompras.vazia().adicionar(leite);
      final derivada = original.adicionar(cafe);

      expect(original.quantidadeDeProdutos, 1);
      expect(derivada.quantidadeDeProdutos, 2);
    });

    test('rotuloDe devolve o rotulo de exibicao, nao a descricao crua', () {
      final lista = const ListaDeCompras.vazia().adicionar(leite);

      expect(lista.rotuloDe('${leite.gtin}'), leite.rotulo);
      // Trava o motivo do rename: a fonte grava em CAIXA ALTA, entao rotulo e
      // descricao sao diferentes de verdade. Sem esta linha, um retorno cru
      // passaria de novo no dia em que alguem "simplificar" o metodo.
      expect(lista.rotuloDe('${leite.gtin}'), isNot(leite.descricao));
      expect(lista.rotuloDe('${cafe.gtin}'), isNull);
    });

    test('GTIN de 14 digitos sobrevive a precisao de inteiro da web', () {
      // 2^53 e o limite exato de um numero em JavaScript. Um DUN-14 vai a
      // 10^14, uma ordem de grandeza abaixo.
      const dun14 = 17898403782387;
      expect(dun14 < 9007199254740992, isTrue);
    });

    test('item de SKU expoe o produto; item de classe devolve nulo', () {
      final lista = const ListaDeCompras.vazia()
          .adicionar(leite)
          .adicionarClasse(classeDoLeite);

      expect(lista.itemDe('${leite.gtin}')!.produto, leite);
      // Nao ha um produto no modo classe: ha um conjunto de marcas aceitas, e
      // qual delas sera comprada e resposta do servidor, por mercado.
      expect(lista.itemDe(classeDoLeite.slug)!.produto, isNull);
    });
  });

  group('ListaDeCompras, modo classe', () {
    test('a classe entra com TODAS as marcas aceitas', () {
      final lista = const ListaDeCompras.vazia().adicionarClasse(classeDoLeite);
      final chave = lista.itens.single.chave as ItemPorClasse;

      // ADR-013 2.1: exigir curadoria de marcas antes do primeiro resultado
      // destruiria o valor do app.
      expect(chave.gtinsAceitos, classeDoLeite.todosOsGtins);
      expect(chave.aceitaTodas, isTrue);
    });

    test('a identidade e o slug, e nao se confunde com GTIN nenhum', () {
      final lista = const ListaDeCompras.vazia().adicionarClasse(classeDoLeite);

      expect(lista.contem('leite-uht-integral-1l'), isTrue);
      // O GTIN da Betania E aceito pela classe, e ainda assim nao esta na
      // lista: o que esta na lista e a classe. Tratar como o mesmo item faria
      // um toque na busca somar quantidade numa classe que o usuario escolheu
      // por outro motivo.
      expect(lista.contemGtin(7898403782387), isFalse);
    });

    test('um produto e a classe que o contem convivem como itens distintos',
        () {
      final lista = const ListaDeCompras.vazia()
          .adicionar(leite)
          .adicionarClasse(classeDoLeite);

      // Nao e caso de laboratorio: e exatamente "fixa o cafe, aceita
      // substituicao no resto" da ADR-013 5, e o backend resolve a disputa de
      // preco por item justamente porque isto e possivel.
      expect(lista.quantidadeDeProdutos, 2);
    });

    test('restringir marcas troca o conjunto aceito e nao a quantidade', () {
      final lista = const ListaDeCompras.vazia()
          .adicionarClasse(classeDoLeite, quantidade: 6)
          .restringirMarcas(classeDoLeite.slug, {7898215152330});

      final item = lista.itens.single;
      final chave = item.chave as ItemPorClasse;

      expect(chave.gtinsAceitos, {7898215152330});
      expect(chave.aceitaTodas, isFalse);
      expect(item.quantidade, 6);
    });

    test('GTIN de fora da classe e ignorado ao restringir', () {
      final lista = const ListaDeCompras.vazia()
          .adicionarClasse(classeDoLeite)
          .restringirMarcas(classeDoLeite.slug, {7898215152330, cafe.gtin});

      // O servidor responderia 400 ("os GTINs [...] nao pertencem a classe").
      // Filtrar aqui transforma uma ida a rede com erro numa interface que nao
      // consegue montar o pedido invalido.
      expect(
        (lista.itens.single.chave as ItemPorClasse).gtinsAceitos,
        {7898215152330},
      );
    });

    test('conjunto vazio nao muda nada, em vez de virar "todas"', () {
      final comUma = const ListaDeCompras.vazia()
          .adicionarClasse(classeDoLeite)
          .restringirMarcas(classeDoLeite.slug, {7898215152330});
      final depois =
          comUma.restringirMarcas(classeDoLeite.slug, const <int>{});

      // As tres saidas possiveis eram erro, "todas" (o oposto do que a pessoa
      // acabou de fazer) e nao mudar nada. Esta ultima e a unica que nao
      // surpreende.
      expect(
        (depois.itens.single.chave as ItemPorClasse).gtinsAceitos,
        {7898215152330},
      );
    });

    test('restringir um item de SKU nao faz nada', () {
      final lista = const ListaDeCompras.vazia()
          .adicionar(leite)
          .restringirMarcas('${leite.gtin}', {7898215152330});

      expect(lista.itens.single.chave, isA<ItemPorSku>());
    });

    test('a mesma classe duas vezes soma a quantidade', () {
      final lista = const ListaDeCompras.vazia()
          .adicionarClasse(classeDoLeite, quantidade: 2)
          .adicionarClasse(classeDoLeite, quantidade: 4);

      expect(lista.quantidadeDeProdutos, 1);
      expect(lista.itens.single.quantidade, 6);
    });

    test('remover e alterar quantidade funcionam pelo slug', () {
      final base =
          const ListaDeCompras.vazia().adicionarClasse(classeDoLeite);

      final comTres = base.alterarQuantidade(classeDoLeite.slug, 3);

      expect(comTres.itens.single.quantidade, 3);
      expect(base.remover(classeDoLeite.slug).estaVazia, isTrue);
    });

    test('rotuloDe devolve o rotulo escrito a mao da classe', () {
      final lista = const ListaDeCompras.vazia().adicionarClasse(classeDoLeite);

      // O rotulo da classe vem do `classes.csv`, ja legivel — nao passa por
      // caixa de nome, ao contrario da descricao de produto, que vem da nota
      // em CAIXA ALTA.
      expect(lista.rotuloDe(classeDoLeite.slug), 'Leite UHT integral 1 L');
    });
  });
}
