import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:mercador_app/dados/dto/classe_dto.dart';

/// Recorte real de `GET /api/classes?termo=leite`.
const _respostaDeExemplo = '''
{
  "slug": "leite-uht-integral-1l",
  "rotulo": "Leite UHT integral 1 L",
  "unidadeMedida": "L",
  "quantidadeEmbalagem": 1.0,
  "membros": [
    {"gtin": "7898403782387", "marca": "BETANIA"},
    {"gtin": "7898215152330", "marca": "ITAMBE"}
  ]
}
''';

void main() {
  group('ClasseDto', () {
    test('le a resposta do backend', () {
      final classe = ClasseDto.doJson(
        jsonDecode(_respostaDeExemplo) as Map<String, Object?>,
      );

      expect(classe.slug, 'leite-uht-integral-1l');
      expect(classe.rotulo, 'Leite UHT integral 1 L');
      expect(classe.unidadeMedida, 'L');
      expect(classe.quantidadeEmbalagem, 1.0);
      expect(classe.membros.length, 2);
      expect(classe.membros.first.gtin, 7898403782387);
      // A marca vem da nota, em caixa alta, e sai em caixa de nome.
      expect(classe.membros.first.rotulo, 'Betania');
      // O rotulo da CLASSE nao passa por caixa de nome: ele foi escrito a mao
      // no classes.csv e ja vem legivel. Passar quebraria "UHT" em "Uht".
      expect(classe.rotulo, contains('UHT'));
    });

    test('o gtin do membro vem como String e volta inteiro', () {
      final classe = ClasseDto.doJson(
        jsonDecode(_respostaDeExemplo) as Map<String, Object?>,
      );

      // O servidor manda texto de proposito: um inteiro de 14 digitos perde
      // precisao no JSON.parse de um cliente JavaScript.
      expect(classe.todosOsGtins, {7898403782387, 7898215152330});
    });

    test('classe sem slug ou sem rotulo falha', () {
      expect(
        () => ClasseDto.doJson(const {'rotulo': 'X', 'membros': []}),
        throwsFormatException,
      );
      expect(
        () => ClasseDto.doJson(const {'slug': 'x', 'membros': []}),
        throwsFormatException,
      );
    });

    test('membro com gtin ilegivel derruba SO ELE, nao a classe', () {
      final classe = ClasseDto.doJson(const {
        'slug': 'c',
        'rotulo': 'C',
        'membros': [
          {'gtin': 'nao numerico', 'marca': 'RUIM'},
          {'gtin': '0', 'marca': 'ZERO'},
          {'gtin': '7898403782387', 'marca': 'BETANIA'},
        ],
      });

      // Uma marca perdida deixa a classe com uma opcao a menos; uma excecao
      // tiraria a classe inteira da busca, e o usuario perderia a substituicao
      // por causa de um campo torto numa marca que talvez nem quisesse.
      expect(classe.membros.length, 1);
      expect(classe.membros.single.gtin, 7898403782387);
    });

    test('membros ausente ou torto da classe sem membro, nao excecao', () {
      expect(
        ClasseDto.doJson(const {'slug': 'c', 'rotulo': 'C'}).temMembros,
        isFalse,
      );
      expect(
        ClasseDto.doJson(const {
          'slug': 'c',
          'rotulo': 'C',
          'membros': 'nao e lista',
        }).temMembros,
        isFalse,
      );
    });

    test('membro sem marca nao inventa nome', () {
      final classe = ClasseDto.doJson(const {
        'slug': 'c',
        'rotulo': 'C',
        'membros': [
          {'gtin': '9'},
        ],
      });

      expect(classe.membros.single.marca, isNull);
      expect(classe.membros.single.rotulo, 'GTIN 9');
    });
  });
}
