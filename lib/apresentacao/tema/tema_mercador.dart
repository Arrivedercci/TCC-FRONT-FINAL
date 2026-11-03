import 'package:flutter/material.dart';

import 'cores.dart';

/// Peso num tipo VARIAVEL.
///
/// `fontWeight` sozinho nao move o eixo `wght`. O Flutter usa `fontWeight`
/// para escolher entre os arquivos declarados no pubspec, e aqui ha um arquivo
/// so por familia — o variavel. Sem `fontVariations`, todo negrito renderiza
/// no peso padrao e nada acusa: nao ha erro, nao ha aviso, o texto so fica
/// fino. Foi o motivo de esta extensao existir em vez de cada tela escrever
/// `fontWeight` solto.
///
/// Os dois vao juntos de proposito: `fontVariations` move o eixo, `fontWeight`
/// mantem a semantica para quem le o codigo e serve de reserva se a fonte nao
/// carregar e o sistema cair numa familia estatica.
extension PesoVariavel on TextStyle {
  TextStyle comPeso(FontWeight peso) {
    // `copyWith` substitui a lista inteira. Preservar os outros eixos importa:
    // a Fraunces carrega `opsz`, e perde-lo deixaria o titulo com o desenho de
    // corpo de texto num tamanho de display.
    final outrosEixos = (fontVariations ?? const <FontVariation>[])
        .where((eixo) => eixo.axis != 'wght');

    return copyWith(
      fontWeight: peso,
      fontVariations: [
        ...outrosEixos,
        FontVariation('wght', peso.value.toDouble()),
      ],
    );
  }
}

/// Tema unico do app.
///
/// As telas nao declaram TextStyle solto: elas pedem `titulo`, `corpo`,
/// `numero` ao tema. Assim a tipografia e uma decisao, nao uma repeticao.
abstract final class TemaMercador {
  /// As duas familias estao EMBARCADAS em `assets/fonts` (ADR-012 pedia isso).
  /// Antes vinham do `google_fonts`, que busca da rede na primeira execucao —
  /// num app de compras que precisa abrir offline, e numa banca com wifi ruim,
  /// isso e o tipo de risco que nao se corre por economia de 460 kB.
  static const String serifa = 'Fraunces';
  static const String sans = 'PublicSans';

  static ThemeData construir() {
    final base = ThemeData(
      useMaterial3: true,
      fontFamily: sans,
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

  /// Fraunces para titulo, Public Sans para o resto.
  static TextTheme _tipografia(TextTheme base) {
    final corpo = base.apply(
      fontFamily: sans,
      bodyColor: Cores.tinta,
      displayColor: Cores.tinta,
    );

    return corpo.copyWith(
      displaySmall: _serifa(tamanho: 30, altura: 1.15, espacamento: -0.3)
          .comPeso(FontWeight.w600),
      headlineSmall: _serifa(tamanho: 24, altura: 1.18).comPeso(FontWeight.w600),
      titleMedium: corpo.titleMedium?.copyWith(fontSize: 15).comPeso(FontWeight.w700),
      bodyMedium: corpo.bodyMedium?.copyWith(fontSize: 14, height: 1.45),
      bodySmall: corpo.bodySmall?.copyWith(
        fontSize: 12.5,
        height: 1.45,
        color: Cores.tintaSuave,
      ),
    );
  }

  /// A Fraunces tem eixo optico: `opsz` acompanha o corpo em que o texto vai
  /// ser desenhado. Deixa-lo no padrao daria a um titulo de 30 px o desenho
  /// pensado para 9 px — hastes grossas e contraste baixo, exatamente o
  /// contrario do que um display pede.
  static TextStyle _serifa({
    required double tamanho,
    double? altura,
    double? espacamento,
  }) =>
      TextStyle(
        fontFamily: serifa,
        fontSize: tamanho,
        height: altura,
        letterSpacing: espacamento,
        color: Cores.tinta,
        fontVariations: [FontVariation('opsz', tamanho.clamp(9.0, 144.0))],
      );

  /// Estilo dos numeros: algarismos de largura fixa, para que as colunas de
  /// preco fiquem alinhadas de uma linha para a outra.
  static TextStyle numero({
    double tamanho = 16,
    FontWeight peso = FontWeight.w700,
    Color cor = Cores.tinta,
  }) =>
      TextStyle(
        fontFamily: sans,
        fontSize: tamanho,
        color: cor,
        fontFeatures: const [FontFeature.tabularFigures()],
      ).comPeso(peso);
}
