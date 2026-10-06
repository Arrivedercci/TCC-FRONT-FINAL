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
  static const Color verdeMedio = Color(0xFF4E8E7F);
  static const Color verdeTenue = Color(0xFFE4EDE9);

  /// Terracota: so dinheiro e alerta. Usar em mais coisas apagaria o sinal.
  static const Color terracota = Color(0xFFA9441C);
}
