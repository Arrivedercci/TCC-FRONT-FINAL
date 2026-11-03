import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:mercador_app/dados/dto/lista_dto.dart';
import 'package:mercador_app/dominio/entidades/lista_de_compras.dart';
import 'package:mercador_app/dominio/entidades/produto.dart';

const _leite = Produto(
  gtin: 7898945133203,
  descricao: 'LEITE DAMARE INTEGRAL 1L',
  unidadeMedida: 'UN',
  quantidadeEmbalagem: 1,
);

const _cafe = Produto(gtin: 7896224814126, descricao: 'CAFE MARATA 250G');

/// O que importa aqui e a VOLTA: o que foi gravado numa sessao tem de ser
/// lido na seguinte sem perder nada e sem derrubar o app quando estiver
/// corrompido.
void main() {
  ListaDeCompras voltaDoDisco(ListaDeCompras original) =>
      ListaDto.doJson(jsonDecode(jsonEncode(ListaDto.paraJson(original)))
          as Map<String, Object?>);

  group('ida e volta', () {
    test('lista vazia', () {
      expect(voltaDoDisco(const ListaDeCompras.vazia()).estaVazia, isTrue);
    });

    test('preserva gtin, quantidade e a ordem', () {
      final original = const ListaDeCompras.vazia()
          .adicionar(_leite, quantidade: 3)
          .adicionar(_cafe);

      final volta = voltaDoDisco(original);

      expect(volta.quantidadeDeProdutos, 2);
      expect(volta.itens[0].produto.gtin, _leite.gtin);
      expect(volta.itens[0].quantidade, 3);
      expect(volta.itens[1].produto.gtin, _cafe.gtin);
      expect(volta.itens[1].quantidade, 1);
    });

    test('preserva os campos opcionais, inclusive quando sao nulos', () {
      final volta = voltaDoDisco(const ListaDeCompras.vazia()
          .adicionar(_leite)
          .adicionar(_cafe));

      expect(volta.itens[0].produto.unidadeMedida, 'UN');
      expect(volta.itens[0].produto.quantidadeEmbalagem, 1);
      expect(volta.itens[1].produto.marca, isNull);
      expect(volta.itens[1].produto.unidadeMedida, isNull);
    });

    test('o gtin sobrevive como String e volta inteiro', () {
      // 7898945133203 passa de 2^43. Gravado como numero, um cliente que
      // passe por JSON.parse na web perderia precisao acima de 2^53 — por
      // isso o formato e o mesmo da API, com gtin em String.
      final json = ListaDto.paraJson(
        const ListaDeCompras.vazia().adicionar(_leite),
      );
      final itens = json['itens']! as List;
      final produto = (itens.first as Map)['produto']! as Map;

      expect(produto['gtin'], isA<String>());
      expect(produto['gtin'], '7898945133203');
    });
  });

  group('o que estiver corrompido nao derruba o app', () {
    test('sem a chave itens', () {
      expect(ListaDto.doJson(const {}).estaVazia, isTrue);
      expect(ListaDto.doJson(const {'itens': 'nao e lista'}).estaVazia, isTrue);
    });

    test('item sem produto ou sem quantidade e pulado', () {
      final lista = ListaDto.doJson(const {
        'itens': [
          {'quantidade': 2},
          {'produto': {'gtin': '1', 'descricao': 'X'}},
          'nem e mapa',
        ],
      });

      expect(lista.estaVazia, isTrue);
    });

    test('UM item ilegivel derruba so ele, nao a lista', () {
      final lista = ListaDto.doJson(const {
        'itens': [
          {
            'produto': {'gtin': 'nao numerico', 'descricao': 'ruim'},
            'quantidade': 1,
          },
          {
            'produto': {'gtin': '7896224814126', 'descricao': 'CAFE MARATA 250G'},
            'quantidade': 2,
          },
        ],
      });

      expect(lista.quantidadeDeProdutos, 1);
      expect(lista.itens.single.produto.gtin, 7896224814126);
      expect(lista.itens.single.quantidade, 2);
    });

    test('quantidade zero ou negativa e descartada', () {
      final lista = ListaDto.doJson(const {
        'itens': [
          {
            'produto': {'gtin': '1', 'descricao': 'X'},
            'quantidade': 0,
          },
          {
            'produto': {'gtin': '2', 'descricao': 'Y'},
            'quantidade': -5,
          },
        ],
      });

      expect(lista.estaVazia, isTrue);
    });
  });
}
