import 'recomendacao.dart' show Criterio;

/// As respostas do BWM (Rezaei, 2015).
///
/// `Criterio` vem de `recomendacao.dart` porque e lá que ele já morava — e ter
/// dois enums de critério no app seria convite a eles divergirem.
///
/// A classe é sempre válida: o construtor rejeita melhor igual a pior e valor
/// fora da escala. A tela monta a resposta em campos anuláveis enquanto o
/// usuário responde e só constrói isto quando tem as cinco respostas, para que
/// não exista "comparação pela metade" circulando pelo app.
class ComparacoesBwm {
  ComparacoesBwm({
    required this.melhor,
    required this.pior,
    required this.melhorSobreMedio,
    required this.melhorSobrePior,
    required this.medioSobrePior,
  }) {
    if (melhor == pior) {
      throw ArgumentError(
        'O critério mais importante e o menos importante não podem ser o '
        'mesmo: $melhor',
      );
    }
    _exigirNaEscala(melhorSobreMedio, 'melhorSobreMedio');
    _exigirNaEscala(melhorSobrePior, 'melhorSobrePior');
    _exigirNaEscala(medioSobrePior, 'medioSobrePior');
  }

  /// Limites da escala de Saaty, usada pelo BWM.
  static const int minimo = 1;
  static const int maximo = 9;

  /// Os âncoras verbais oferecidos, e portanto também QUAIS valores da escala
  /// o formulário mostra — esta é a única definição dos dois, para que não
  /// exista uma lista de valores podendo divergir da lista de significados.
  ///
  /// Os mesmos âncoras nas três perguntas, de propósito: variar as opções entre
  /// elas enviesaria cada resposta de um jeito diferente, e as três respostas
  /// de uma pessoa precisam ser comparáveis entre si — é da relação entre elas
  /// que sai o ξ. (Antes esta frase dizia "e com as dos outros respondentes",
  /// o que supunha o painel descartado em 03/11; a razão de fundo não mudou.)
  ///
  /// 2, 4, 6 e 8 existem na escala de Saaty mas não têm âncora verbal. Ficam de
  /// fora do formulário porque oferecer número sem âncora pede ao respondente
  /// que invente o significado — e aí dois respondentes que marcam 4 não
  /// disseram a mesma coisa. O domínio continua aceitando 1 a 9, para a carga
  /// de um questionário em papel onde alguém marcou entre dois âncoras.
  static const Map<int, String> ancoras = {
    1: 'igual',
    3: 'moderadamente mais',
    5: 'fortemente mais',
    7: 'muito fortemente mais',
    9: 'extremamente mais',
  };

  final Criterio melhor;
  final Criterio pior;

  /// a_BM — quanto o melhor supera o do meio.
  final int melhorSobreMedio;

  /// a_BW — quanto o melhor supera o pior.
  final int melhorSobrePior;

  /// a_MW — quanto o do meio supera o pior.
  final int medioSobrePior;

  /// O critério que não é nem o melhor nem o pior.
  Criterio get medio => Criterio.values.firstWhere(
        (criterio) => criterio != melhor && criterio != pior,
      );

  /// Consistência cardinal do BWM: a_BM × a_MW = a_BW.
  ///
  /// Serve para explicar, não para validar. Inconsistência é informação — é o
  /// que o ξ mede — e corrigir as respostas do respondente para zerá-la seria
  /// fabricar o dado.
  bool get perfeitamenteConsistentes =>
      melhorSobreMedio * medioSobrePior == melhorSobrePior;

  static void _exigirNaEscala(int valor, String campo) {
    if (valor < minimo || valor > maximo) {
      throw ArgumentError('$campo deve estar entre $minimo e $maximo: $valor');
    }
  }
}
