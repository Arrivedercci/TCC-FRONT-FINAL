import 'package:flutter_test/flutter_test.dart';
import 'package:mercador_app/dominio/entidades/chave_da_lista.dart';
import 'package:mercador_app/dominio/entidades/classe_de_produto.dart';
import 'package:mercador_app/dominio/entidades/produto.dart';

const _umaMarca = ClasseDeProduto(
  slug: 'oleo-soja-900ml',
  rotulo: 'Óleo de soja 900 mL',
  membros: [MarcaDaClasse(gtin: 7891107101621, marca: 'SOYA')],
);

const _tresMarcas = ClasseDeProduto(
  slug: 'leite-uht-integral-1l',
  rotulo: 'Leite UHT integral 1 L',
  membros: [
    MarcaDaClasse(gtin: 1, marca: 'BETANIA'),
    MarcaDaClasse(gtin: 2, marca: 'ITAMBE'),
    MarcaDaClasse(gtin: 3, marca: 'PIRACANJUBA'),
  ],
);

const _semMarcaDeclarada = ClasseDeProduto(
  slug: 'farinha-trigo-tipo1-1kg',
  rotulo: 'Farinha de trigo tipo 1 1 kg',
  membros: [MarcaDaClasse(gtin: 9)],
);

void main() {
  group('ItemPorSku', () {
    test('a identidade e o GTIN em texto, igual ao chaveId do servidor', () {
      const chave = ItemPorSku(Produto(gtin: 7898403782387, descricao: 'X'));
      expect(chave.id, '7898403782387');
      expect(chave.gtinsAceitos, {7898403782387});
    });

    test('nao oferece escolha de marca', () {
      const chave = ItemPorSku(Produto(gtin: 1, descricao: 'X'));
      // Quem escolheu um produto nao escolheu uma classe, e oferecer "1 marca"
      // para desmarcar seria oferecer a opcao de esvaziar o proprio item.
      expect(chave.aceitaEscolhaDeMarca, isFalse);
    });

    test('o rotulo passa por caixa de nome, porque a fonte grava em maiuscula',
        () {
      const chave = ItemPorSku(
        Produto(gtin: 1, descricao: 'LEITE UHT INTEGRAL BETANIA 1L'),
      );
      expect(chave.rotulo, 'Leite Uht Integral Betania 1L');
    });
  });

  group('ItemPorClasse', () {
    test('a identidade e o slug', () {
      expect(ItemPorClasse(_tresMarcas).id, 'leite-uht-integral-1l');
    });

    test('aceitos ausente significa todas as marcas', () {
      final chave = ItemPorClasse(_tresMarcas);
      expect(chave.gtinsAceitos, {1, 2, 3});
      expect(chave.aceitaTodas, isTrue);
    });

    test('GTIN que nao pertence a classe e descartado', () {
      final chave = ItemPorClasse(_tresMarcas, aceitos: {2, 99});
      expect(chave.gtinsAceitos, {2});
    });

    test('classe de uma marca so nao oferece escolha', () {
      // Desmarcar a unica marca deixaria o item sem nenhuma, e o servidor
      // recusa conjunto aceito vazio com 400.
      expect(ItemPorClasse(_umaMarca).aceitaEscolhaDeMarca, isFalse);
      expect(ItemPorClasse(_tresMarcas).aceitaEscolhaDeMarca, isTrue);
    });

    test('o conjunto aceito e imutavel', () {
      final chave = ItemPorClasse(_tresMarcas);
      expect(() => chave.gtinsAceitos.add(4), throwsUnsupportedError);
    });

    test('o detalhe mostra o NUMERO quando todas valem', () {
      expect(ItemPorClasse(_tresMarcas).detalhe, '3 marcas');
    });

    test('o detalhe mostra QUAIS quando o usuario restringiu', () {
      final chave = ItemPorClasse(_tresMarcas, aceitos: {1, 2});
      // O numero sozinho esconderia a escolha dele, que e a informacao que
      // muda o resultado da consulta.
      expect(chave.detalhe, 'Betania e Itambe (2 de 3)');
    });

    test('mais de duas marcas aceitas resumem com "e mais N"', () {
      final chave = ItemPorClasse(
        const ClasseDeProduto(
          slug: 'c',
          rotulo: 'C',
          membros: [
            MarcaDaClasse(gtin: 1, marca: 'A'),
            MarcaDaClasse(gtin: 2, marca: 'B'),
            MarcaDaClasse(gtin: 3, marca: 'C'),
            MarcaDaClasse(gtin: 4, marca: 'D'),
            MarcaDaClasse(gtin: 5, marca: 'E'),
          ],
        ),
        aceitos: {1, 2, 3, 4},
      );
      expect(chave.detalhe, 'A, B e mais 2 (4 de 5)');
    });

    test('membro sem marca declarada cai no GTIN, sem inventar nome', () {
      final chave = ItemPorClasse(_semMarcaDeclarada);
      // "Sem marca" afirmaria algo que o dado nao diz; o GTIN e feio e honesto.
      expect(_semMarcaDeclarada.membros.single.rotulo, 'GTIN 9');
      expect(chave.detalhe, '1 marca');
    });

    test('comMarcas devolve uma chave nova, sem mexer na antiga', () {
      final antes = ItemPorClasse(_tresMarcas);
      final depois = antes.comMarcas({2});

      expect(antes.gtinsAceitos, {1, 2, 3});
      expect(depois.gtinsAceitos, {2});
    });
  });
}
