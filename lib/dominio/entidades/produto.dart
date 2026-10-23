import '../../core/texto.dart';

/// Um produto do catalogo, identificado pelo GTIN.
///
/// O GTIN e `int` e nao `String`. Em Dart nativo `int` tem 64 bits; na web
/// ele e um numero de ponto flutuante, exato ate 2^53 (cerca de 9 x 10^15).
/// Um GTIN-13 vai a 10^13 e um DUN-14 a 10^14: os dois cabem com folga de
/// uma ordem de grandeza. Se algum dia entrar um identificador maior, este
/// campo vira String antes de qualquer outra coisa.
class Produto {
  const Produto({
    required this.gtin,
    required this.descricao,
    this.marca,
    this.unidadeMedida,
    this.quantidadeEmbalagem,
    this.categoria,
  });

  final int gtin;
  final String descricao;
  final String? marca;
  final String? unidadeMedida;
  final double? quantidadeEmbalagem;
  final String? categoria;

  /// O nome como a tela mostra. A fonte grava em CAIXA ALTA; aqui ele vira
  /// caixa de nome. `descricao` continua crua, para busca e para o que for
  /// comparado com o dado.
  String get rotulo => emCaixaDeNome(descricao);

  /// "Betania · 1 L" — o que aparece embaixo do nome nas listagens.
  String get detalhe {
    final partes = <String>[
      if (marca != null && marca!.isNotEmpty) marca!,
      if (embalagem != null) embalagem!,
    ];
    return partes.join(' · ');
  }

  String? get embalagem {
    final quantidade = quantidadeEmbalagem;
    final unidade = unidadeMedida;
    if (quantidade == null || unidade == null) return null;
    final inteiro = quantidade == quantidade.roundToDouble();
    final numero = inteiro
        ? quantidade.toStringAsFixed(0)
        : quantidade.toStringAsFixed(3).replaceAll('.', ',');
    return '$numero $unidade';
  }

  @override
  bool operator ==(Object other) => other is Produto && other.gtin == gtin;

  @override
  int get hashCode => gtin.hashCode;
}
