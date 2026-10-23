import 'package:flutter_test/flutter_test.dart';
import 'package:mercador_app/core/texto.dart';

/// Os casos vieram de uma varredura nas 404 descricoes distintas do censo de
/// 30/09 e nos 21 bairros da base, nao de imaginacao: cada grupo abaixo e um
/// defeito que a varredura mostrou.
void main() {
  group('bairros', () {
    test('conectivo fica minusculo, menos no inicio', () {
      expect(emCaixaDeNome('BOCA DO RIO'), 'Boca do Rio');
      expect(emCaixaDeNome('CAMINHO DAS ARVORES'), 'Caminho das Arvores');
    });

    test('A REGRESSAO: conectivo de duas letras nao pode cair na regra de sigla',
        () {
      // "DO" tem duas letras. Se a regra de sigla curta rodasse primeiro,
      // sairia "Boca DO Rio" — foi o que aconteceu na primeira versao.
      expect(emCaixaDeNome('BOCA DO RIO'), isNot(contains('DO')));
      expect(emCaixaDeNome('OLEO DE SOJA SOYA 900ML'), 'Oleo de Soja Soya 900ML');
    });

    test('numeral romano sobrevive', () {
      expect(emCaixaDeNome('CABULA VI'), 'Cabula VI');
    });

    test('hifen separa nome proprio', () {
      expect(emCaixaDeNome('CHAME-CHAME'), 'Chame-Chame');
    });

    test('palavra feita so de letras romanas NAO e numeral', () {
      // A forma frouxa [IVXLCDM]+ casaria com estas e as deixaria gritando.
      expect(emCaixaDeNome('MIL'), 'Mil');
      expect(emCaixaDeNome('CIDADE'), 'Cidade');
    });
  });

  group('produtos', () {
    test('o caso que motivou tudo', () {
      expect(
        emCaixaDeNome('LEITE LIQUIDO INTEGRAL BETANIA 1L'),
        'Leite Liquido Integral Betania 1L',
      );
    });

    test('medida fica intacta', () {
      expect(emCaixaDeNome('CAFE MARATA 250G'), 'Cafe Marata 250G');
      expect(emCaixaDeNome('OLEO SOJA LIZA 900ML'), 'Oleo Soja Liza 900ML');
      expect(
        emCaixaDeNome('ACUCAR CRISTAL 1KG CAETE 30X1X1KG'),
        'Acucar Cristal 1KG Caete 30X1X1KG',
      );
      expect(
        emCaixaDeNome('LEITE BETANIA INT 3%GORD 1L'),
        'Leite Betania Int 3%GORD 1L',
      );
    });

    test('tipo de grao fica intacto', () {
      expect(
        emCaixaDeNome('FEIJAO CAR KICALDO TP1 1KG'),
        'Feijao Car Kicaldo TP1 1KG',
      );
      expect(
        emCaixaDeNome('ARROZ PARB T2 EMOCOES 1KG'),
        'Arroz Parb T2 Emocoes 1KG',
      );
    });

    test('ponto e barra separam partes', () {
      expect(emCaixaDeNome('ACUC.CRIST.AGROVALE'), 'Acuc.Crist.Agrovale');
      expect(emCaixaDeNome('CAFE STA.CLARA VACUO'), 'Cafe Sta.Clara Vacuo');
      expect(
        emCaixaDeNome('MANTEIGA C/SAL BETANIA 200G'),
        'Manteiga C/Sal Betania 200G',
      );
    });

    test('abreviacao de duas letras nao vira "Mp"', () {
      expect(emCaixaDeNome('MP ACUCAR CRISTAL 1KG'), 'MP Acucar Cristal 1KG');
      expect(emCaixaDeNome('MANT VENEZA C/S 200G'), 'Mant Veneza C/S 200G');
    });

    test('marca grudada na medida nao conta como medida', () {
      // "MINGOTE1KG" contem digito mas nao COMECA com digito: capitaliza.
      expect(
        emCaixaDeNome('ARROZ PARB TIO MINGOTE1KG'),
        'Arroz Parb Tio Mingote1kg',
      );
    });

    test('erro de digitacao da fonte e preservado, nao corrigido', () {
      expect(
        emCaixaDeNome('LRITE BETANIA INTEGRAL DESNATADO 1L'),
        'Lrite Betania Integral Desnatado 1L',
      );
    });
  });

  group('bordas', () {
    test('vazio e so espaco devolvem o que entrou', () {
      expect(emCaixaDeNome(''), '');
      expect(emCaixaDeNome('   '), '   ');
    });

    test('espacos repetidos colapsam', () {
      expect(emCaixaDeNome('LEITE    BETANIA'), 'Leite Betania');
    });
  });
}
