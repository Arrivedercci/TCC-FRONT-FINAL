import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mercador_app/apresentacao/widgets/folha_de_marcas.dart';
import 'package:mercador_app/dominio/entidades/chave_da_lista.dart';
import 'package:mercador_app/dominio/entidades/classe_de_produto.dart';

/// Os dois codigos reais de leite Betania e uma marca de nome unico.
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

/// A folha nao depende do escopo do app: ela recebe a chave e devolve o
/// conjunto aceito. Da para abri-la sozinha, sem aparelhos de rede.
Future<void> abrir(WidgetTester tester, ClasseDeProduto classe) async {
  await tester.pumpWidget(
    MaterialApp(
      home: Scaffold(
        body: Builder(
          builder: (context) => TextButton(
            onPressed: () => unawaited(
              abrirFolhaDeMarcas(context, chave: ItemPorClasse(classe)),
            ),
            child: const Text('abrir'),
          ),
        ),
      ),
    ),
  );
  await tester.tap(find.text('abrir'));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('a marca repetida mostra a apresentação antes do GTIN',
      (tester) async {
    await abrir(tester, _leite);

    // Duas linhas "Betania" indistinguiveis era o defeito. O GTIN continua
    // atras: e o que o leitor de tela tem de unico e o que a pessoa compara
    // com a embalagem.
    expect(find.text('Betânia'), findsNWidgets(2));
    expect(
      find.text('integral 1 L com tampa · GTIN 7898403782387'),
      findsOneWidget,
    );
    expect(find.text('integral 1 L · GTIN 7898403780130'), findsOneWidget);
  });

  testWidgets('a marca de nome único continua só com o GTIN', (tester) async {
    await abrir(tester, _leite);

    // Ela TEM apresentacao e mesmo assim nao mostra: o que decide e o empate
    // de nomes, nao a existencia do texto.
    expect(find.text('GTIN 7898215151708'), findsOneWidget);
  });

  testWidgets('sem apresentação a folha cai no GTIN', (tester) async {
    // Base carregada antes da migração V3.
    const coxa = ClasseDeProduto(
      slug: 'coxa-frango-congelada-1kg',
      rotulo: 'Coxa de frango congelada 1 kg',
      membros: [
        MarcaDaClasse(gtin: 7893000005969, marca: 'Sadia'),
        MarcaDaClasse(gtin: 7893000436800, marca: 'Sadia'),
      ],
    );

    await abrir(tester, coxa);

    expect(find.text('GTIN 7893000005969'), findsOneWidget);
    expect(find.text('GTIN 7893000436800'), findsOneWidget);
  });
}
