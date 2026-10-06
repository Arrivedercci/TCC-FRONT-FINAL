import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import 'cores.dart';

/// Tema unico do app.
///
/// As telas nao declaram TextStyle solto: elas pedem `titulo`, `corpo`,
/// `numero` ao tema. Assim a tipografia e uma decisao, nao uma repeticao.
abstract final class TemaMercador {
  static ThemeData construir() {
    final base = ThemeData(
      useMaterial3: true,
      scaffoldBackgroundColor: Cores.papel,
      colorScheme: ColorScheme.fromSeed(
        seedColor: Cores.verde,
        primary: Cores.verde,
        surface: Cores.superficie,
        onSurface: Cores.tinta,
        error: Cores.terracota,
      ),
    );

    return base.copyWith(
      textTheme: _tipografia(base.textTheme),
      appBarTheme: const AppBarTheme(
        backgroundColor: Cores.papel,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        foregroundColor: Cores.tinta,
        centerTitle: false,
      ),
      dividerTheme: const DividerThemeData(
        color: Cores.divisoria,
        thickness: 1,
        space: 1,
      ),
      snackBarTheme: const SnackBarThemeData(
        backgroundColor: Cores.tinta,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  /// Fraunces para titulo, Public Sans para o resto. Em producao, baixe os
  /// .ttf e declare em `fonts:` no pubspec: google_fonts busca da rede na
  /// primeira execucao, e um app de compras precisa abrir offline.
  static TextTheme _tipografia(TextTheme base) {
    final corpo = GoogleFonts.publicSansTextTheme(base).apply(
      bodyColor: Cores.tinta,
      displayColor: Cores.tinta,
    );
    return corpo.copyWith(
      displaySmall: GoogleFonts.fraunces(
        fontSize: 30,
        fontWeight: FontWeight.w600,
        height: 1.15,
        letterSpacing: -0.3,
        color: Cores.tinta,
      ),
      headlineSmall: GoogleFonts.fraunces(
        fontSize: 24,
        fontWeight: FontWeight.w600,
        height: 1.18,
        color: Cores.tinta,
      ),
      titleMedium: corpo.titleMedium?.copyWith(
        fontSize: 15,
        fontWeight: FontWeight.w700,
      ),
      bodyMedium: corpo.bodyMedium?.copyWith(fontSize: 14, height: 1.45),
      bodySmall: corpo.bodySmall?.copyWith(
        fontSize: 12.5,
        height: 1.45,
        color: Cores.tintaSuave,
      ),
    );
  }

  /// Estilo dos numeros: algarismos de largura fixa, para que as colunas de
  /// preco fiquem alinhadas de uma linha para a outra.
  static TextStyle numero({
    double tamanho = 16,
    FontWeight peso = FontWeight.w700,
    Color cor = Cores.tinta,
  }) =>
      GoogleFonts.publicSans(
        fontSize: tamanho,
        fontWeight: peso,
        color: cor,
        fontFeatures: const [FontFeature.tabularFigures()],
      );
}
