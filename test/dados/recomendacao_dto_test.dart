import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:mercador_app/dados/dto/recomendacao_dto.dart';
import 'package:mercador_app/dominio/entidades/lista_de_compras.dart';
import 'package:mercador_app/dominio/entidades/localizacao.dart';
import 'package:mercador_app/dominio/entidades/pedido_de_recomendacao.dart';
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

  group('PedidoDto', () {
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
      expect(corpo['itens'], [
        {'gtin': 7898403782387, 'quantidade': 6},
      ]);
    });
  });
}
