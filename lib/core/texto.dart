/// Caixa de nome proprio para texto que chega da fonte em CAIXA ALTA.
///
/// O Preco da Hora grava descricao de produto e bairro em maiusculas. Caixa
/// alta destroi a forma da palavra — o olho le o contorno antes das letras —
/// entao "LEITE LIQUIDO INTEGRAL BETANIA 1L" e mais lento de ler e ocupa duas
/// linhas onde "Leite Liquido Integral Betania 1L" ocupa uma.
///
/// E formatacao, nao correcao do dado: o valor cru continua sendo o que vai e
/// volta da API e o que identifica o registro.
///
/// Caixa de TITULO e nao de frase, de proposito. Caixa de frase ("Leite
/// liquido integral betania") exigiria saber quais palavras sao marca, e nada
/// no dado diz isso. Capitalizar todas erra menos: acerta a marca e so deixa
/// um adjetivo em maiuscula.
///
/// O que NAO se inventa: acento. A fonte grava "ACUCAR" e "BETANIA", e sai
/// "Acucar" e "Betania". Adivinhar acento criaria dado que ninguem observou —
/// e erraria em "MARATA", que e Marata mesmo.
///
/// Conferido contra as 404 descricoes distintas do censo de 30/09 e contra os
/// 21 bairros da base. Ver `test/core/texto_test.dart`.
library;

const Set<String> _conectivos = {
  'de', 'da', 'do', 'das', 'dos', 'e', 'com', 'sem', 'em', 'a', 'ao', 'para',
};

/// Romano ESTRITO: casa "VI" e "XIV", recusa "MIL" e "DULAR". A forma frouxa
/// `[IVXLCDM]+` manteria em maiuscula qualquer palavra feita so dessas letras.
final RegExp _romano = RegExp(
  r'^M{0,3}(CM|CD|D?C{0,3})(XC|XL|L?X{0,3})(IX|IV|V?I{0,3})$',
);

/// Medida: comeca com digito. "1KG", "250G", "900ML", "20X250G", "3%GORD".
///
/// A regra olha o INICIO e nao "contem digito": "MINGOTE1KG", que aparece na
/// base com a marca grudada na medida, continuaria gritando.
final RegExp _medida = RegExp(r'^\d');

/// Tipo de grao e variante: "T1", "T2", "TP1", "T1L".
final RegExp _tipo = RegExp(r'^[A-Z]{1,3}\d+$');

final RegExp _espacos = RegExp(r'\s+');

String emCaixaDeNome(String bruto) {
  final palavras = bruto.trim().split(_espacos);
  final saida = <String>[];

  for (var i = 0; i < palavras.length; i++) {
    final palavra = palavras[i];
    if (palavra.isEmpty) continue;

    if (_medida.hasMatch(palavra) ||
        _tipo.hasMatch(palavra) ||
        _romano.hasMatch(palavra)) {
      saida.add(palavra);
      continue;
    }

    // Os conectivos vem ANTES da regra de token curto. Na ordem inversa,
    // "DO" e "DE" caem em "duas letras ou menos, fica cru" e "BOCA DO RIO"
    // vira "Boca DO Rio".
    final minuscula = palavra.toLowerCase();
    if (i > 0 && _conectivos.contains(minuscula)) {
      saida.add(minuscula);
      continue;
    }

    // Sigla curta fica como esta: "MP", "SJ", "CX", "PT", "C". Capitalizar
    // daria "Mp" e "Sj", que leem pior que a sigla.
    if (palavra.length <= 2) {
      saida.add(palavra);
      continue;
    }

    saida.add(_capitalizarPartes(minuscula));
  }

  return saida.isEmpty ? bruto : saida.join(' ');
}

bool _ehSeparador(String caractere) =>
    caractere == '-' || caractere == '.' || caractere == '/';

/// Capitaliza cada parte separada por hifen, ponto ou barra.
///
/// Sao tres separadores porque a base usa os tres: "CHAME-CHAME",
/// "ACUC.CRIST.AGROVALE" e "C/SAL". Tratar so o hifen deixaria
/// "Acuc.crist.agrovale".
///
/// Feito a mao e nao com `split(RegExp)`: em Dart o split com grupo de
/// captura nao devolve os separadores, e eles precisam sobreviver.
String _capitalizarPartes(String palavra) {
  final construtor = StringBuffer();
  var inicioDeParte = true;

  for (final caractere in palavra.split('')) {
    if (_ehSeparador(caractere)) {
      construtor.write(caractere);
      inicioDeParte = true;
      continue;
    }
    construtor.write(inicioDeParte ? caractere.toUpperCase() : caractere);
    inicioDeParte = false;
  }

  return construtor.toString();
}
