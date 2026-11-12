import 'package:flutter_test/flutter_test.dart';
import 'package:mercador_app/dominio/entidades/classe_de_produto.dart';

/// Os dois codigos reais de leite Betania, mais duas marcas de nome unico.
/// O caso que motivou a migracao V3: antes dela a tela mostrava duas linhas
/// "Betania" iguais, e desmarcar uma era escolher no escuro.
const _leite = ClasseDeProduto(
  slug: 'leite-uht-integral-1l',
  rotulo: 'Leite UHT integral 1 L',
  membros: [
    MarcaDaClasse(
      gtin: 7898403782387,
      marca: 'Betânia',
      apresentacao: 'integral 1 L com tampa',
    ),
    MarcaDaClasse(
      gtin: 7898403780130,
      marca: 'Betânia',
      apresentacao: 'integral 1 L',
    ),
    MarcaDaClasse(
      gtin: 7898215151708,
      marca: 'Piracanjuba',
      apresentacao: 'integral 1 L',
    ),
  ],
);

void main() {
  group('distinção de marca repetida', () {
    test('a marca que repete recebe a apresentação, nos dois membros', () {
      expect(_leite.distincaoDe(7898403782387), 'integral 1 L com tampa');
      expect(_leite.distincaoDe(7898403780130), 'integral 1 L');
    });

    test('a marca de nome único não recebe nada', () {
      // A apresentacao embaixo de TODAS as marcas repetiria o rotulo da classe
      // ("integral 1 L" sob "Leite UHT integral 1 L") e gastaria uma linha para
      // nao dizer nada. A Piracanjuba TEM apresentacao e mesmo assim nao
      // mostra: o que decide e o empate, nao a existencia do texto.
      expect(_leite.distincaoDe(7898215151708), isNull);
    });

    test('sem apresentação não há o que mostrar, nem havendo empate', () {
      // Base carregada antes da V3. A folha cai no GTIN, que e feio e honesto.
      const semTexto = ClasseDeProduto(
        slug: 'coxa-frango-congelada-1kg',
        rotulo: 'Coxa de frango congelada 1 kg',
        membros: [
          MarcaDaClasse(gtin: 7893000005969, marca: 'Sadia'),
          MarcaDaClasse(gtin: 7893000436800, marca: 'Sadia'),
        ],
      );

      expect(semTexto.distincaoDe(7893000005969), isNull);
      expect(semTexto.distincaoDe(7893000436800), isNull);
    });

    test('gtin que não é da classe não quebra nem inventa', () {
      expect(_leite.distincaoDe(1), isNull);
      expect(_leite.membroDe(1), isNull);
    });

    test('o rótulo visível carrega a distinção só onde ela é necessária', () {
      final betania = _leite.membroDe(7898403782387)!;
      final piracanjuba = _leite.membroDe(7898215151708)!;

      expect(_leite.rotuloVisivelDe(betania), 'Betânia · integral 1 L com tampa');
      expect(_leite.rotuloVisivelDe(piracanjuba), 'Piracanjuba');
    });

    test('a linha da lista não diz "Betânia e Betânia"', () {
      // Com as duas Betanias aceitas, o detalhe da linha precisa dizer QUAIS
      // duas; repetir o nome seria pior que nao dizer nada.
      final detalhe =
          _leite.descricaoDasMarcas({7898403782387, 7898403780130});

      expect(detalhe, contains('integral 1 L com tampa'));
      expect(detalhe, isNot('Betânia e Betânia'));
    });

    test('nome único continua curto na linha da lista', () {
      expect(
        _leite.descricaoDasMarcas({7898215151708}),
        'Piracanjuba',
      );
    });
  });
}
