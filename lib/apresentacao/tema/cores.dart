import 'package:flutter/material.dart';

/// Paleta do app. Nenhuma cor literal aparece nas telas: mudar o tom do verde
/// e mexer aqui, num lugar so.
abstract final class Cores {
  /// Fundo de papel, nao branco: o branco puro contra texto quase preto
  /// cansa a leitura de uma lista longa de precos.
  static const Color papel = Color(0xFFF6F3EC);
  static const Color superficie = Color(0xFFFFFFFF);
  static const Color superficieTenue = Color(0xFFEFEADF);

  static const Color tinta = Color(0xFF1C1917);
  static const Color tintaMedia = Color(0xFF44403C);
  static const Color tintaSuave = Color(0xFF57534E);

  static const Color borda = Color(0xFFE4DED2);
  static const Color divisoria = Color(0xFFF0EBE1);
  static const Color trilha = Color(0xFFE7E2D8);

  /// Verde: identidade e acao.
  static const Color verde = Color(0xFF17564A);
  static const Color verdeEscuro = Color(0xFF0E3F36);
  /// Barras de nota e de contribuicao, e o icone de "ja esta na lista".
  ///
  /// Era 0xFF4E8E7F e foi escurecido: contra a trilha (0xFFE7E2D8) aquele tom
  /// dava 2,96:1, abaixo dos 3:1 que a WCAG exige de elemento grafico. A barra
  /// de nota e o resultado do metodo, e so dava para ver quanto estava cheia
  /// no primeiro colocado, que usa o verde cheio. Este tom da 4,04:1 e continua
  /// claramente mais claro que `verde` (6,60:1), que e o que separa a barra
  /// destacada das demais.
  static const Color verdeMedio = Color(0xFF3E7764);
  static const Color verdeTenue = Color(0xFFE4EDE9);

  /// Terracota: so dinheiro e alerta. Usar em mais coisas apagaria o sinal.
  static const Color terracota = Color(0xFFA9441C);
}
