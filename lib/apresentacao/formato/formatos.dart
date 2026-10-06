import 'package:intl/intl.dart';

/// Formatacao pt-BR num lugar so.
abstract final class Formatos {
  static final NumberFormat _moeda =
      NumberFormat.currency(locale: 'pt_BR', symbol: r'R$', decimalDigits: 2);

  static String moeda(double valor) => _moeda.format(valor);

  static String distancia(double km) {
    if (km < 1) return '${(km * 1000).round()} m';
    return '${km.toStringAsFixed(1).replaceAll('.', ',')} km';
  }

  /// A nota vai de 0 a 100 e chega do servidor com uma casa decimal.
  /// Formatar com mais casas do que ela tem inventaria precisao.
  static String nota(double valor) =>
      valor.toStringAsFixed(1).replaceAll('.', ',');

  /// A contribuicao de um criterio e um numero pequeno (0 ate o peso dele),
  /// e por isso precisa de tres casas para nao virar tudo "0,2".
  static String contribuicao(double valor) =>
      valor.toStringAsFixed(3).replaceAll('.', ',');

  static String porcentagem(double fracao) => '${(fracao * 100).round()}%';

  /// "7 de 7 itens" e mais legivel que "100% de completude" na lista.
  static String completude(double fracao, int totalDeItens) {
    final cobertos = (fracao * totalDeItens).round();
    return '$cobertos de $totalDeItens itens';
  }
}
