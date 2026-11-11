import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:mercador_app/dados/dto/recomendacao_dto.dart';
import 'package:mercador_app/dominio/entidades/lista_de_compras.dart';
import 'package:mercador_app/dominio/entidades/localizacao.dart';
import 'package:mercador_app/dominio/entidades/pedido_de_recomendacao.dart';
import 'package:mercador_app/dominio/entidades/classe_de_produto.dart';
import 'package:mercador_app/dominio/entidades/produto.dart';
import 'package:mercador_app/dominio/entidades/recomendacao.dart';

/// Recorte de uma resposta do backend com um mercado da base de 3 km.
///
/// Os numeros fecham entre si: score e a soma das contribuicoes (0,2) e
/// nota = (1 - score) * 100 = 80. Um exemplo que nao fecha passa a testar o
/// parser contra dados que o servidor nunca produziria.
const _respostaDeExemplo = '''
{
  "situacao": "OK",
  "estrategia": "SAW",
  "pesos": {"preco": 0.5, "distancia": 0.2, "completude": 0.3},
  "candidatosEncontrados": 114,
  "eliminadosPeloPiso": 68,
  "mercados": [
    {
      "cnpj": "12345678000199",
      "nome": "ATAKAREJO NOVO HORIZONTE",
      "nota": 80.0,
      "custoCestaEstimado": 190.94,
      "distanciaKm": 2.8,
      "completude": 1.0,
      "itensFaltantes": [],
      "criterioQueMaisPesou": "DISTANCIA",
      "contribuicoes": {"PRECO": 0.0, "DISTANCIA": 0.2, "COMPLETUDE": 0.0}
    }
  ]
}
''';

void main() {
  group('RecomendacaoDto', () {
    test('le a resposta do backend', () {
      final json = jsonDecode(_respostaDeExemplo) as Map<String, Object?>;
      final recomendacao = RecomendacaoDto.doJson(json);

      expect(recomendacao.situacao, SituacaoDaRecomendacao.ok);
      expect(recomendacao.pesos.preco, 0.5);
      expect(recomendacao.candidatosEncontrados, 114);

      final mercado = recomendacao.mercados.single;
      expect(mercado.nome, 'ATAKAREJO NOVO HORIZONTE');
      expect(mercado.custoCestaEstimado, 190.94);
      expect(mercado.cestaCompleta, isTrue);
      // O mais barato da base e tambem o mais distante: a distancia e o
      // unico criterio que tira nota dele.
      expect(mercado.criterioQueMaisPesou, Criterio.distancia);
      expect(mercado.contribuicoes[Criterio.preco], 0.0);
      // A nota chega de 0 a 100; a barra desenha de 0 a 1.
      expect(mercado.nota, 80.0);
      expect(mercado.notaNormalizada, 0.8);
    });

    test('situacao desconhecida falha em vez de virar OK', () {
      // Se um valor novo do enum do servidor virasse "ok" por descuido, o app
      // mostraria lista vazia como se fosse resposta boa.
      final json = jsonDecode(_respostaDeExemplo) as Map<String, Object?>
        ..['situacao'] = 'SITUACAO_QUE_AINDA_NAO_EXISTE';

      expect(() => RecomendacaoDto.doJson(json), throwsFormatException);
    });

    test('nenhumMercadoCompleto reconhece a cesta parcial', () {
      final json = jsonDecode(_respostaDeExemplo) as Map<String, Object?>;
      final mercados = json['mercados']! as List;
      (mercados.first as Map<String, Object?>)
        ..['completude'] = 0.875
        ..['itensFaltantes'] = [7897318507016];

      final recomendacao = RecomendacaoDto.doJson(json);

      expect(recomendacao.temMercados, isTrue);
      expect(recomendacao.quantidadeCompleta, 0);
      expect(recomendacao.nenhumMercadoCompleto, isTrue);
    });
  });

  group('RecomendacaoDto, modo classe', () {
    Map<String, Object?> comItem(Map<String, Object?> item) {
      final json = jsonDecode(_respostaDeExemplo) as Map<String, Object?>;
      final mercado = (json['mercados']! as List).first as Map<String, Object?>;
      mercado['itens'] = [item];
      return json;
    }

    test('le chaveId, rotulo, marca e origem', () {
      final recomendacao = RecomendacaoDto.doJson(comItem(const {
        'gtin': 7898403782387,
        'chaveId': 'leite-uht-integral-1l',
        'rotulo': 'Leite UHT integral 1 L',
        'marcaEscolhida': 'BETANIA',
        'quantidade': 6,
        'precoUnitario': 6.08,
        'subtotal': 36.48,
        'imputado': false,
        'semReferencia': false,
        'origem': 'LOCAL',
      }),);

      final item = recomendacao.mercados.single.itens.single;
      expect(item.chaveId, 'leite-uht-integral-1l');
      expect(item.rotulo, 'Leite UHT integral 1 L');
      expect(item.marcaEscolhida, 'BETANIA');
      expect(item.origem, OrigemDoItem.local);
      expect(item.vendidoAqui, isTrue);
    });

    test('item de classe imputado vem sem gtin, e isso e legitimo', () {
      final recomendacao = RecomendacaoDto.doJson(comItem(const {
        'gtin': null,
        'chaveId': 'acucar-cristal-1kg',
        'rotulo': 'Açúcar cristal 1 kg',
        'marcaEscolhida': null,
        'quantidade': 1,
        'precoUnitario': 3.79,
        'subtotal': 3.79,
        'origem': 'IMPUTADO',
      }),);

      final item = recomendacao.mercados.single.itens.single;
      // Nenhuma marca aceita estava neste mercado, logo nao houve escolha.
      // O campo era `?? 0`, e zero afirmaria um GTIN que nao existe.
      expect(item.gtin, isNull);
      expect(item.imputado, isTrue);
      // A tela nao pode montar "GTIN null": o slug e a unica identificacao
      // honesta que sobra.
      expect(item.rotuloOuId, 'Açúcar cristal 1 kg');
      expect(item.idParaLista, 'acucar-cristal-1kg');
    });

    test('sem o campo origem, as duas flags antigas ainda respondem', () {
      final imputado = RecomendacaoDto.doJson(comItem(const {
        'gtin': 1,
        'quantidade': 1,
        'imputado': true,
        'semReferencia': false,
      }),);
      final semReferencia = RecomendacaoDto.doJson(comItem(const {
        'gtin': 1,
        'quantidade': 1,
        'imputado': false,
        'semReferencia': true,
      }),);

      // Caminho de volta para resposta de servidor anterior a V2.
      expect(
        imputado.mercados.single.itens.single.origem,
        OrigemDoItem.imputado,
      );
      expect(
        semReferencia.mercados.single.itens.single.origem,
        OrigemDoItem.semReferencia,
      );
    });

    test('as duas flags verdadeiras resolvem pelo estado conservador', () {
      final recomendacao = RecomendacaoDto.doJson(comItem(const {
        'gtin': 1,
        'quantidade': 1,
        'imputado': true,
        'semReferencia': true,
      }),);

      // Combinacao que o servidor nunca produz, mas que o formato de duas
      // flags permitia escrever. `semReferencia` tira o item do custo e do
      // denominador da completude, em vez de cobrar por um preco duvidoso.
      expect(
        recomendacao.mercados.single.itens.single.origem,
        OrigemDoItem.semReferencia,
      );
    });

    test('origem desconhecida falha em vez de virar LOCAL', () {
      // Mesmo motivo de `situacao`: um estado novo do servidor virando `local`
      // diria que o mercado vende algo que ele nao vende, e isso entra na
      // conta da cesta.
      expect(
        () => RecomendacaoDto.doJson(comItem(const {
          'gtin': 1,
          'quantidade': 1,
          'origem': 'ESTADO_QUE_AINDA_NAO_EXISTE',
        }),),
        throwsFormatException,
      );
    });

    test('uma classe faltante conta, mesmo fora de itensFaltantes', () {
      final json = jsonDecode(_respostaDeExemplo) as Map<String, Object?>;
      final mercado = (json['mercados']! as List).first as Map<String, Object?>;
      mercado
        ..['completude'] = 0.889
        ..['itensFaltantes'] = const <int>[]
        ..['itensFaltantesIds'] = const ['acucar-cristal-1kg'];

      final recomendado = RecomendacaoDto.doJson(json).mercados.single;

      // `itensFaltantes` so carrega SKU, porque classe nao tem GTIN. Olhar so
      // esse campo marcaria como completa uma cesta a que falta uma classe.
      expect(recomendado.itensFaltantesIds, ['acucar-cristal-1kg']);
      expect(recomendado.cestaCompleta, isFalse);
    });
  });

  group('PedidoDto', () {
    const classeDoCafe = ClasseDeProduto(
      slug: 'cafe-torrado-moido-250g',
      rotulo: 'Café torrado e moído 250 g',
      membros: [
        MarcaDaClasse(gtin: 7896224814126, marca: 'MARATA'),
        MarcaDaClasse(gtin: 7891021006071, marca: 'MELITTA'),
      ],
    );

    PedidoDeRecomendacao pedidoCom(ListaDeCompras lista) =>
        PedidoDeRecomendacao(
          lista: lista,
          origem: const Coordenada(latitude: -12.95, longitude: -38.44),
          raioKm: 3,
        );

    test('classe inteira manda so o slug', () {
      final corpo = PedidoDto.paraJson(
        pedidoCom(
          const ListaDeCompras.vazia()
              .adicionarClasse(classeDoCafe, quantidade: 2),
        ),
      );

      // Sem `gtinsAceitos`: a classe pode ter ganhado uma marca desde a ultima
      // vez que o app a leu, e mandar a lista velha congelaria o conjunto
      // aceito numa foto antiga sem ninguem pedir.
      expect(corpo['itens'], [
        {'classe': 'cafe-torrado-moido-250g', 'quantidade': 2},
      ]);
    });

    test('classe restrita manda as marcas, ordenadas', () {
      final corpo = PedidoDto.paraJson(
        pedidoCom(
          const ListaDeCompras.vazia().adicionarClasse(
            classeDoCafe,
            aceitos: {7896224814126},
          ),
        ),
      );

      expect(corpo['itens'], [
        {
          'classe': 'cafe-torrado-moido-250g',
          'gtinsAceitos': [7896224814126],
          'quantidade': 1,
        },
      ]);
    });

    test('os dois modos convivem numa lista', () {
      final corpo = PedidoDto.paraJson(
        pedidoCom(
          const ListaDeCompras.vazia()
              .adicionar(
                const Produto(gtin: 7898403782387, descricao: 'leite'),
                quantidade: 6,
              )
              .adicionarClasse(classeDoCafe),
        ),
      );

      // "Fixa o cafe, aceita substituicao no resto" da ADR-013 5, ao
      // contrario: fixa o leite e aceita substituicao no cafe.
      expect(corpo['itens'], [
        {'gtin': 7898403782387, 'quantidade': 6},
        {'classe': 'cafe-torrado-moido-250g', 'quantidade': 1},
      ]);
    });

    test('o corpo enviado nao carrega pesos', () {
      final lista = const ListaDeCompras.vazia().adicionar(
        const Produto(gtin: 7898403782387, descricao: 'leite'),
        quantidade: 6,
      );
      final corpo = PedidoDto.paraJson(
        PedidoDeRecomendacao(
          lista: lista,
          origem: const Coordenada(latitude: -12.95, longitude: -38.44),
          raioKm: 3,
        ),
      );

      // Omitir "pesos" e uma decisao, nao um esquecimento: com o campo
      // ausente, o servidor usa os pesos configurados.
      expect(corpo.containsKey('pesos'), isFalse);
      expect(corpo['raioKm'], 3.0);
      // BYTE A BYTE o que o app mandava antes da V2. Nao e nostalgia: e a
      // prova de que a mudanca e aditiva — o servidor recebe de um app novo
      // com lista de SKUs exatamente o que recebia do antigo, logo o
      // experimento da ADR-013 continua comparavel.
      expect(corpo['itens'], [
        {'gtin': 7898403782387, 'quantidade': 6},
      ]);
    });
  });
}
