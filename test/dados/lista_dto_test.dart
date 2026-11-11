import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:mercador_app/dados/dto/lista_dto.dart';
import 'package:mercador_app/dominio/entidades/chave_da_lista.dart';
import 'package:mercador_app/dominio/entidades/classe_de_produto.dart';
import 'package:mercador_app/dominio/entidades/lista_de_compras.dart';
import 'package:mercador_app/dominio/entidades/produto.dart';

const _leite = Produto(
  gtin: 7898945133203,
  descricao: 'LEITE DAMARE INTEGRAL 1L',
  unidadeMedida: 'UN',
  quantidadeEmbalagem: 1,
);

const _cafe = Produto(gtin: 7896224814126, descricao: 'CAFE MARATA 250G');

const _classeDoCafe = ClasseDeProduto(
  slug: 'cafe-torrado-moido-250g',
  rotulo: 'Café torrado e moído 250 g',
  unidadeMedida: 'G',
  quantidadeEmbalagem: 250,
  membros: [
    MarcaDaClasse(gtin: 7896224814126, marca: 'MARATA'),
    MarcaDaClasse(gtin: 7891021006071, marca: 'MELITTA'),
    MarcaDaClasse(gtin: 7896005800011, marca: 'TRES CORACOES'),
  ],
);

/// O que importa aqui e a VOLTA: o que foi gravado numa sessao tem de ser
/// lido na seguinte sem perder nada e sem derrubar o app quando estiver
/// corrompido.
void main() {
  ListaDeCompras voltaDoDisco(ListaDeCompras original) => ListaDto.doJson(
        jsonDecode(jsonEncode(ListaDto.paraJson(original)))
            as Map<String, Object?>,
      );

  group('ida e volta, modo SKU', () {
    test('lista vazia', () {
      expect(voltaDoDisco(const ListaDeCompras.vazia()).estaVazia, isTrue);
    });

    test('preserva gtin, quantidade e a ordem', () {
      final original = const ListaDeCompras.vazia()
          .adicionar(_leite, quantidade: 3)
          .adicionar(_cafe);

      final volta = voltaDoDisco(original);

      expect(volta.quantidadeDeProdutos, 2);
      expect(volta.itens[0].produto!.gtin, _leite.gtin);
      expect(volta.itens[0].quantidade, 3);
      expect(volta.itens[1].produto!.gtin, _cafe.gtin);
      expect(volta.itens[1].quantidade, 1);
    });

    test('preserva os campos opcionais, inclusive quando sao nulos', () {
      final volta = voltaDoDisco(
        const ListaDeCompras.vazia().adicionar(_leite).adicionar(_cafe),
      );

      expect(volta.itens[0].produto!.unidadeMedida, 'UN');
      expect(volta.itens[0].produto!.quantidadeEmbalagem, 1);
      expect(volta.itens[1].produto!.marca, isNull);
      expect(volta.itens[1].produto!.unidadeMedida, isNull);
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

    test('o item de SKU grava o MESMO formato de antes da V2', () {
      final json = ListaDto.paraJson(
        const ListaDeCompras.vazia().adicionar(_cafe, quantidade: 2),
      );
      final item = (json['itens']! as List).single as Map<String, Object?>;

      // Prova de que a mudanca e aditiva no disco: uma lista gravada antes da
      // V2 so tem itens nesta forma, e por isso le sem tratamento especial —
      // nao ha versao a migrar.
      expect(item.keys.toSet(), {'produto', 'quantidade'});
      expect(item['quantidade'], 2);
    });
  });

  group('ida e volta, modo classe', () {
    test('preserva o slug, o rotulo, os membros e as marcas aceitas', () {
      final volta = voltaDoDisco(
        const ListaDeCompras.vazia().adicionarClasse(
          _classeDoCafe,
          aceitos: {7896224814126, 7891021006071},
          quantidade: 2,
        ),
      );

      final chave = volta.itens.single.chave as ItemPorClasse;
      expect(chave.id, 'cafe-torrado-moido-250g');
      expect(chave.classe.rotulo, 'Café torrado e moído 250 g');
      expect(chave.classe.membros.length, 3);
      expect(chave.gtinsAceitos, {7896224814126, 7891021006071});
      expect(volta.itens.single.quantidade, 2);
    });

    test('grava as marcas aceitas AINDA QUE sejam todas', () {
      final json = ListaDto.paraJson(
        const ListaDeCompras.vazia().adicionarClasse(_classeDoCafe),
      );
      final item = (json['itens']! as List).single as Map<String, Object?>;

      // No nivel do ITEM, nao dentro de `classe`: o conjunto aceito e escolha
      // do usuario, e o mapa `classe` guarda a forma de `/api/classes`.
      expect(item.keys.toSet(), {'classe', 'gtinsAceitos', 'quantidade'});
      // Omitir quando e "todas" pareceria economia, e nao e: a classe pode
      // ganhar uma marca nova entre duas sessoes, e ai "todas" de ontem
      // passaria a incluir uma marca que o usuario nunca viu.
      expect((item['gtinsAceitos']! as List).length, 3);
    });

    test('uma lista com os dois modos volta inteira', () {
      final volta = voltaDoDisco(
        const ListaDeCompras.vazia()
            .adicionar(_leite, quantidade: 6)
            .adicionarClasse(_classeDoCafe),
      );

      expect(volta.quantidadeDeProdutos, 2);
      expect(volta.itens[0].chave, isA<ItemPorSku>());
      expect(volta.itens[1].chave, isA<ItemPorClasse>());
    });

    test('o gtin do membro tambem vai como String', () {
      final json = ListaDto.paraJson(
        const ListaDeCompras.vazia().adicionarClasse(_classeDoCafe),
      );
      final item = (json['itens']! as List).single as Map<String, Object?>;
      final classe = item['classe']! as Map<String, Object?>;
      final membro = (classe['membros']! as List).first as Map;

      expect(membro['gtin'], isA<String>());
    });
  });

  group('o que estiver corrompido nao derruba o app', () {
    test('sem a chave itens', () {
      expect(ListaDto.doJson(const {}).estaVazia, isTrue);
      expect(ListaDto.doJson(const {'itens': 'nao e lista'}).estaVazia, isTrue);
    });

    test('item sem chave ou sem quantidade e pulado', () {
      final lista = ListaDto.doJson(const {
        'itens': [
          {'quantidade': 2},
          {
            'produto': {'gtin': '1', 'descricao': 'X'},
          },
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
            'produto': {
              'gtin': '7896224814126',
              'descricao': 'CAFE MARATA 250G',
            },
            'quantidade': 2,
          },
        ],
      });

      expect(lista.quantidadeDeProdutos, 1);
      expect(lista.itens.single.produto!.gtin, 7896224814126);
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

    test('classe gravada SEM MEMBRO legivel nao volta', () {
      final lista = ListaDto.doJson(const {
        'itens': [
          {
            'classe': {
              'slug': 'farinha-mandioca-1kg',
              'rotulo': 'Farinha de mandioca 1 kg',
              'membros': [],
            },
            'gtinsAceitos': <String>[],
            'quantidade': 1,
          },
        ],
      });

      // Ela nao poderia entrar na lista de novo — o dominio recusa conjunto
      // aceito vazio — e o servidor responderia 400. Descartar a linha e
      // melhor que restaurar um item que so pode dar erro na proxima consulta.
      expect(lista.estaVazia, isTrue);
    });

    test('classe sem slug ou sem rotulo e pulada', () {
      final lista = ListaDto.doJson(const {
        'itens': [
          {
            'classe': {
              'rotulo': 'Sem slug',
              'membros': [
                {'gtin': '1'},
              ],
            },
            'quantidade': 1,
          },
        ],
      });

      expect(lista.estaVazia, isTrue);
    });

    test('classe cuja restricao SUMIU da classe volta aceitando todas', () {
      final lista = ListaDto.doJson(const {
        'itens': [
          {
            'classe': {
              'slug': 'acucar-cristal-1kg',
              'rotulo': 'Açúcar cristal 1 kg',
              'membros': [
                {'gtin': '1', 'marca': 'CAETE'},
              ],
            },
            // A marca que a pessoa havia escolhido saiu do catalogo — foi o
            // que a curadoria de 10/11 fez com cinco GTINs.
            'gtinsAceitos': ['7898963108993'],
            'quantidade': 1,
          },
        ],
      });

      // O item SOBREVIVE. Se a intersecao fosse deixada para o construtor, o
      // assert dele lancaria AssertionError, que nao e FormatException e
      // portanto escaparia do catch e levaria a lista inteira.
      expect(lista.quantidadeDeProdutos, 1);
      expect((lista.itens.single.chave as ItemPorClasse).gtinsAceitos, {1});
    });

    test('classe com gtinsAceitos fora dos membros cai nos membros validos',
        () {
      final lista = ListaDto.doJson(const {
        'itens': [
          {
            'classe': {
              'slug': 'c',
              'rotulo': 'C',
              'membros': [
                {'gtin': '1', 'marca': 'A'},
                {'gtin': '2', 'marca': 'B'},
              ],
            },
            'gtinsAceitos': ['1', '999'],
            'quantidade': 1,
          },
        ],
      });

      expect(
        (lista.itens.single.chave as ItemPorClasse).gtinsAceitos,
        {1},
      );
    });
  });
}
