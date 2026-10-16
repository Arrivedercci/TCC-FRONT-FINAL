import 'localizacao.dart';

/// Um ponto de partida que o usuario pode escolher em vez de dar a localizacao.
///
/// A coordenada e a mediana das coordenadas dos MERCADOS do bairro, nao o
/// centro do bairro. Isso e proposital — o ponto cai dentro da area coberta
/// pela coleta — mas faz dela uma origem declarada e aproximada, nao uma
/// estimativa de onde o usuario esta. Num bairro com mercados aglomerados as
/// distancias saem curtas; num bairro com mercados espalhados, o ponto pode
/// ficar longe de todos.
///
/// Mediana e nao media porque o campo bairro da fonte tem rotulo errado em
/// pelo menos dois mercados, e a media e arrastada por eles. O calculo e do
/// servidor; aqui so se recebe o ponto.
class OrigemSugerida {
  const OrigemSugerida({
    required this.bairro,
    required this.coordenada,
    required this.mercados,
  });

  /// Como o bairro esta gravado na base: caixa alta, sem acento.
  final String bairro;

  final Coordenada coordenada;

  /// Quantos mercados daquele bairro tem preco vigente.
  final int mercados;

  static const Set<String> _conectivos = {'de', 'da', 'do', 'das', 'dos', 'e'};

  static final RegExp _romano = RegExp(r'^[IVXLCDM]+$');

  static final RegExp _espacos = RegExp(r'\s+');

  /// "BOCA DO RIO" -> "Boca do Rio"; "CABULA VI" -> "Cabula VI".
  ///
  /// A formatacao vive aqui, e nao numa coluna do banco, porque e decisao de
  /// apresentacao: o identificador continua sendo o valor cru, que e o que vai
  /// e volta da API.
  ///
  /// O caso do numeral romano importa: capitalizar palavra por palavra
  /// transformaria "CABULA VI" em "Cabula Vi", que parece defeito. A regra olha
  /// a palavra inteira e so preserva a caixa quando ela e composta apenas de
  /// letras romanas — nenhum nome de bairro da base cai nisso por acidente,
  /// porque qualquer vogal fora de I e V (A, E, O) ja exclui a palavra.
  String get rotulo {
    final palavras = bairro.trim().split(_espacos);
    final saida = <String>[];

    for (var i = 0; i < palavras.length; i++) {
      final palavra = palavras[i];
      if (palavra.isEmpty) continue;

      if (_romano.hasMatch(palavra)) {
        saida.add(palavra);
        continue;
      }

      final minuscula = palavra.toLowerCase();
      if (i > 0 && _conectivos.contains(minuscula)) {
        saida.add(minuscula);
        continue;
      }

      saida.add(_capitalizarPartes(minuscula));
    }

    return saida.isEmpty ? bairro : saida.join(' ');
  }

  /// "chame-chame" -> "Chame-Chame": o hifen tambem separa nome proprio.
  static String _capitalizarPartes(String palavra) => palavra
      .split('-')
      .map((parte) =>
          parte.isEmpty ? parte : parte[0].toUpperCase() + parte.substring(1))
      .join('-');

  /// "19 mercados" / "1 mercado".
  String get detalhe => mercados == 1 ? '1 mercado' : '$mercados mercados';

  /// A identidade e o bairro: a API devolve um registro por bairro, e e por ele
  /// que o seletor reconhece a opcao escolhida.
  @override
  bool operator ==(Object other) =>
      other is OrigemSugerida && other.bairro == bairro;

  @override
  int get hashCode => bairro.hashCode;
}
