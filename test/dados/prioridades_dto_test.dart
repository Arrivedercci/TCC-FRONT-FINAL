import 'package:flutter_test/flutter_test.dart';
import 'package:mercador_app/dados/dto/prioridades_dto.dart';
import 'package:mercador_app/dominio/entidades/comparacoes_bwm.dart';
import 'package:mercador_app/dominio/entidades/pesos_elicitados.dart';
import 'package:mercador_app/dominio/entidades/prioridades.dart';
import 'package:mercador_app/dominio/entidades/recomendacao.dart';

/// Um registro válido, para servir de base às variações inválidas.
Map<String, Object?> registroValido() => {
      'versao': 1,
      'elicitadasEm': '2026-11-03T14:30:00.000',
      'respostas': {
        'melhor': 'COMPLETUDE',
        'pior': 'DISTANCIA',
        'melhorSobreMedio': 3,
        'melhorSobrePior': 5,
        'medioSobrePior': 3,
      },
      'pesos': {
        'preco': 0.2444445,
        'distancia': 0.1111111,
        'completude': 0.6444440,
      },
      'xi': 0.0888,
      'ordemPreservada': true,
      'mereceRevisao': false,
    };

/// A mesma coisa com um campo trocado. Sem isto cada caso inválido repetiria o
/// registro inteiro, e a diferença — que é o ponto do caso — some no meio.
Map<String, Object?> com(String campo, Object? valor) =>
    registroValido()..[campo] = valor;

void main() {
  group('ida e volta', () {
    test('o que foi gravado volta igual', () {
      final original = PrioridadesPersonalizadas(
        respostas: ComparacoesBwm(
          melhor: Criterio.completude,
          pior: Criterio.distancia,
          melhorSobreMedio: 3,
          melhorSobrePior: 5,
          medioSobrePior: 3,
        ),
        elicitados: const PesosElicitados(
          pesos: Pesos(preco: 0.25, distancia: 0.15, completude: 0.6),
          xi: 0.0888,
          ordemPreservada: true,
          mereceRevisao: false,
        ),
        elicitadasEm: DateTime(2026, 11, 3, 14, 30),
      );

      final volta = PrioridadesDto.doJson(PrioridadesDto.paraJson(original));

      expect(volta.respostas.melhor, Criterio.completude);
      expect(volta.respostas.pior, Criterio.distancia);
      expect(volta.respostas.melhorSobreMedio, 3);
      expect(volta.respostas.melhorSobrePior, 5);
      expect(volta.respostas.medioSobrePior, 3);
      expect(volta.elicitados.pesos.preco, 0.25);
      expect(volta.elicitados.pesos.distancia, 0.15);
      expect(volta.elicitados.pesos.completude, 0.6);
      expect(volta.elicitados.xi, 0.0888);
      expect(volta.elicitados.ordemPreservada, isTrue);
      expect(volta.elicitados.mereceRevisao, isFalse);
      expect(volta.elicitadasEm, DateTime(2026, 11, 3, 14, 30));
    });

    test('a folga absorve o arredondamento do servidor', () {
      // 0,2444445 + 0,1111111 + 0,6444440 = 0,9999996. O servidor devolve os
      // pesos arredondados, então a soma quase nunca é 1,0 exato em ponto
      // flutuante, e recusar isso recusaria todo registro legítimo.
      expect(
        PrioridadesDto.doJson(registroValido()).elicitados.pesos.preco,
        0.2444445,
      );
    });
  });

  group('registro que não serve', () {
    test('versão desconhecida', () {
      expect(
        () => PrioridadesDto.doJson(com('versao', 2)),
        throwsA(isA<FormatException>()),
      );
    });

    test('versão ausente', () {
      expect(
        () => PrioridadesDto.doJson(com('versao', null)),
        throwsA(isA<FormatException>()),
      );
    });

    test('os pesos não somam 1', () {
      expect(
        () => PrioridadesDto.doJson(com('pesos', {
          'preco': 0.5,
          'distancia': 0.3,
          'completude': 0.3,
        }),),
        throwsA(isA<FormatException>()),
      );
    });

    test('um peso negativo', () {
      expect(
        () => PrioridadesDto.doJson(com('pesos', {
          'preco': -0.1,
          'distancia': 0.4,
          'completude': 0.7,
        }),),
        throwsA(isA<FormatException>()),
      );
    });

    test('falta um critério nos pesos', () {
      // O caso que justifica não haver default: com zero no lugar do ausente,
      // a soma daria 1 e o vetor passaria — plausível e errado.
      expect(
        () => PrioridadesDto.doJson(com('pesos', {
          'preco': 0.3,
          'completude': 0.7,
        }),),
        throwsA(isA<FormatException>()),
      );
    });

    test('os pesos não são um objeto', () {
      expect(
        () => PrioridadesDto.doJson(com('pesos', 'nenhum')),
        throwsA(isA<FormatException>()),
      );
    });

    test('xi ausente', () {
      expect(
        () => PrioridadesDto.doJson(com('xi', null)),
        throwsA(isA<FormatException>()),
      );
    });

    test('diagnóstico de consistência ausente', () {
      expect(
        () => PrioridadesDto.doJson(com('ordemPreservada', null)),
        throwsA(isA<FormatException>()),
      );
    });

    test('data ilegível', () {
      expect(
        () => PrioridadesDto.doJson(com('elicitadasEm', 'ontem')),
        throwsA(isA<FormatException>()),
      );
    });

    test('critério desconhecido nas respostas', () {
      expect(
        () => PrioridadesDto.doJson(com('respostas', {
          'melhor': 'PRECINHO',
          'pior': 'DISTANCIA',
          'melhorSobreMedio': 3,
          'melhorSobrePior': 5,
          'medioSobrePior': 3,
        }),),
        throwsA(isA<FormatException>()),
      );
    });

    test('melhor igual ao pior vira FormatException, não ArgumentError', () {
      // O construtor de ComparacoesBwm recusa isso com ArgumentError, que é
      // erro de programação. Vindo do armazenamento é registro adulterado, e
      // precisa chegar à camada de dados como registro ilegível.
      expect(
        () => PrioridadesDto.doJson(com('respostas', {
          'melhor': 'PRECO',
          'pior': 'PRECO',
          'melhorSobreMedio': 3,
          'melhorSobrePior': 5,
          'medioSobrePior': 3,
        }),),
        throwsA(isA<FormatException>()),
      );
    });

    test('comparação fora da escala de 1 a 9', () {
      expect(
        () => PrioridadesDto.doJson(com('respostas', {
          'melhor': 'COMPLETUDE',
          'pior': 'DISTANCIA',
          'melhorSobreMedio': 3,
          'melhorSobrePior': 12,
          'medioSobrePior': 3,
        }),),
        throwsA(isA<FormatException>()),
      );
    });
  });
}
