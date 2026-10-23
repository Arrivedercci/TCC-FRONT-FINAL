import '../../core/texto.dart';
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

  /// "BOCA DO RIO" -> "Boca do Rio"; "CABULA VI" -> "Cabula VI".
  ///
  /// A regra mora em `core/texto.dart` porque a descricao de produto precisa
  /// exatamente da mesma: as duas vem da mesma fonte, em CAIXA ALTA. Duas
  /// copias da regra divergiriam na primeira correcao.
  String get rotulo => emCaixaDeNome(bairro);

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
