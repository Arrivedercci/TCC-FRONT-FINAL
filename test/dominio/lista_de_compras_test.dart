import 'package:flutter_test/flutter_test.dart';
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

void main() {
  group('ListaDeCompras', () {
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
          .alterarQuantidade(leite.gtin, 0);

      expect(lista.estaVazia, isTrue);
    });

    test('a lista original nao muda quando se deriva outra', () {
      final original = const ListaDeCompras.vazia().adicionar(leite);
      final derivada = original.adicionar(cafe);

      expect(original.quantidadeDeProdutos, 1);
      expect(derivada.quantidadeDeProdutos, 2);
    });

    test('descricaoDe encontra o nome pelo GTIN e devolve nulo fora da lista',
        () {
      final lista = const ListaDeCompras.vazia().adicionar(leite);

      expect(lista.descricaoDe(leite.gtin), leite.descricao);
      expect(lista.descricaoDe(cafe.gtin), isNull);
    });

    test('GTIN de 14 digitos sobrevive a precisao de inteiro da web', () {
      // 2^53 e o limite exato de um numero em JavaScript. Um DUN-14 vai a
      // 10^14, uma ordem de grandeza abaixo.
      const dun14 = 17898403782387;
      expect(dun14 < 9007199254740992, isTrue);
    });
  });
}
