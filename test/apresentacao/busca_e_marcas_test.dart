import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mercador_app/app/dependencias.dart';
import 'package:mercador_app/app/mercador_app.dart';
import 'package:mercador_app/core/erros.dart';
import 'package:mercador_app/core/resultado.dart';
import 'package:mercador_app/dominio/entidades/classe_de_produto.dart';
import 'package:mercador_app/dominio/entidades/comparacoes_bwm.dart';
import 'package:mercador_app/dominio/entidades/lista_de_compras.dart';
import 'package:mercador_app/dominio/entidades/localizacao.dart';
import 'package:mercador_app/dominio/entidades/origem_sugerida.dart';
import 'package:mercador_app/dominio/entidades/pedido_de_recomendacao.dart';
import 'package:mercador_app/dominio/entidades/pesos_elicitados.dart';
import 'package:mercador_app/dominio/entidades/prioridades.dart';
import 'package:mercador_app/dominio/entidades/produto.dart';
import 'package:mercador_app/dominio/entidades/recomendacao.dart';
import 'package:mercador_app/dominio/repositorios/deposito_da_lista.dart';
import 'package:mercador_app/dominio/repositorios/deposito_de_prioridades.dart';
import 'package:mercador_app/dominio/repositorios/repositorio_de_classes.dart';
import 'package:mercador_app/dominio/repositorios/repositorio_de_origens.dart';
import 'package:mercador_app/dominio/repositorios/repositorio_de_pesos.dart';
import 'package:mercador_app/dominio/repositorios/repositorio_de_produtos.dart';
import 'package:mercador_app/dominio/repositorios/repositorio_de_recomendacoes.dart';
import 'package:mercador_app/dominio/repositorios/servico_de_localizacao.dart';

const _classeDoLeite = ClasseDeProduto(
  slug: 'leite-uht-integral-1l',
  rotulo: 'Leite UHT integral 1 L',
  membros: [
    MarcaDaClasse(gtin: 1, marca: 'BETANIA'),
    MarcaDaClasse(gtin: 2, marca: 'ITAMBE'),
    MarcaDaClasse(gtin: 3, marca: 'PIRACANJUBA'),
  ],
);

/// A manteiga Aviacao em lata: excluida da classe por patamar de preco
/// distinto, e por isso devolvida como AVULSA. E o caso que justifica as duas
/// secoes da tela de busca.
const _aviacao = Produto(
  gtin: 7896331100051,
  descricao: 'MANTEIGA AVIACAO LATA 200G',
  marca: 'Aviação',
);

class _Classes implements RepositorioDeClasses {
  @override
  Future<Resultado<List<ClasseDeProduto>>> buscarPorTermo(
    String termo,
  ) async =>
      const Sucesso([_classeDoLeite]);
}

class _Produtos implements RepositorioDeProdutos {
  @override
  Future<Resultado<List<Produto>>> buscarPorTermo(String termo) async =>
      const Sucesso([_aviacao]);
}

class _SemRecomendacoes implements RepositorioDeRecomendacoes {
  @override
  Future<Resultado<Recomendacao>> recomendar(
    PedidoDeRecomendacao pedido,
  ) async =>
      const Sucesso(
        Recomendacao(
          situacao: SituacaoDaRecomendacao.semMercadosNoRaio,
          estrategia: 'SAW',
          pesos: Pesos(preco: 0.5, distancia: 0.2, completude: 0.3),
          candidatosEncontrados: 0,
          eliminadosPeloPiso: 0,
          mercados: [],
        ),
      );
}

class _LocalizacaoFixa implements ServicoDeLocalizacao {
  @override
  Future<Resultado<Coordenada>> posicaoAtual() async =>
      const Sucesso(Coordenada(latitude: -12.95, longitude: -38.44));
}

class _SemOrigens implements RepositorioDeOrigens {
  @override
  Future<Resultado<List<OrigemSugerida>>> listar() async =>
      const Sucesso(<OrigemSugerida>[]);
}

class _SemPesos implements RepositorioDePesos {
  @override
  Future<Resultado<PesosElicitados>> elicitar(
    ComparacoesBwm comparacoes,
  ) async =>
      const Falha(SemConexao());
}

/// Aparelho com a lista que o teste mandar nele.
class _Deposito implements DepositoDaLista {
  _Deposito([this._guardada = const ListaDeCompras.vazia()]);

  ListaDeCompras _guardada;

  @override
  Future<ListaDeCompras> ler() async => _guardada;

  @override
  Future<void> gravar(ListaDeCompras lista) async => _guardada = lista;
}

class _SemPrioridades implements DepositoDePrioridades {
  @override
  Future<Resultado<Prioridades>> carregar() async =>
      const Sucesso(PrioridadesPadrao());

  @override
  Future<Resultado<Prioridades>> salvar(
    PrioridadesPersonalizadas prioridades,
  ) async =>
      Sucesso(prioridades);

  @override
  Future<Resultado<Prioridades>> limpar() async =>
      const Sucesso(PrioridadesPadrao());
}

Dependencias _dependencias({ListaDeCompras? lista}) => Dependencias.de(
      produtos: _Produtos(),
      classes: _Classes(),
      recomendacoes: _SemRecomendacoes(),
      localizacao: _LocalizacaoFixa(),
      origens: _SemOrigens(),
      pesos: _SemPesos(),
      depositoDaLista: _Deposito(lista ?? const ListaDeCompras.vazia()),
      depositoDePrioridades: _SemPrioridades(),
    );

/// Sobe o app, vai para a busca e espera a consulta com espera de digitacao.
Future<void> abrirBuscaPor(WidgetTester tester, String termo) async {
  await tester.pumpWidget(MercadorApp(dependencias: _dependencias()));
  await tester.pumpAndSettle();

  await tester.tap(find.text('Buscar produto'));
  await tester.pumpAndSettle();

  await tester.enterText(find.byType(TextField), termo);
  // 350 ms de digitacao parada antes de consultar.
  await tester.pump(const Duration(milliseconds: 400));
  await tester.pumpAndSettle();
}

void main() {
  group('tela de busca', () {
    testWidgets('mostra classes e produtos avulsos em secoes separadas',
        (tester) async {
      await abrirBuscaPor(tester, 'leite');

      // A diferenca entre as duas secoes muda o resultado da consulta e nao e
      // adivinhavel: classe aceita troca de marca, avulso nao.
      expect(find.text('CLASSES DE PRODUTO'), findsOneWidget);
      expect(find.text('PRODUTOS AVULSOS'), findsOneWidget);
      expect(find.text('Leite UHT integral 1 L'), findsOneWidget);
      expect(find.text('Manteiga Aviacao Lata 200G'), findsOneWidget);
    });

    testWidgets('o cartao da classe mostra quantas marcas e quais',
        (tester) async {
      await abrirBuscaPor(tester, 'leite');

      expect(
        find.text('3 marcas · Betania, Itambe e mais 1'),
        findsOneWidget,
      );
    });

    testWidgets('adicionar a classe a coloca na lista com todas as marcas',
        (tester) async {
      await abrirBuscaPor(tester, 'leite');

      await tester.tap(
        find.byTooltip('Adicionar Leite UHT integral 1 L'),
      );
      await tester.pumpAndSettle();
      await tester.pageBack();
      await tester.pumpAndSettle();

      // ADR-013 2.1: todas aceitas por padrao. Exigir curadoria de marcas
      // antes do primeiro resultado destruiria o valor do app.
      expect(find.text('Leite UHT integral 1 L'), findsOneWidget);
      expect(find.text('3 marcas'), findsOneWidget);
    });

    testWidgets('o produto avulso entra sem marca nenhuma a escolher',
        (tester) async {
      await abrirBuscaPor(tester, 'manteiga');

      await tester.tap(find.byTooltip('Adicionar Manteiga Aviacao Lata 200G'));
      await tester.pumpAndSettle();
      await tester.pageBack();
      await tester.pumpAndSettle();

      expect(find.textContaining('marcas'), findsNothing);
    });
  });

  group('folha de marcas', () {
    Future<void> abrirAListaComClasse(WidgetTester tester) async {
      await tester.pumpWidget(
        MercadorApp(
          dependencias: _dependencias(
            lista: const ListaDeCompras.vazia()
                .adicionarClasse(_classeDoLeite, quantidade: 6),
          ),
        ),
      );
      await tester.pumpAndSettle();
    }

    testWidgets('a linha de classe diz quantas marcas e abre a folha',
        (tester) async {
      await abrirAListaComClasse(tester);

      expect(find.text('3 marcas'), findsOneWidget);

      await tester.tap(find.text('3 marcas'));
      await tester.pumpAndSettle();

      expect(find.textContaining('Marque as marcas que você aceita'),
          findsOneWidget,);
      expect(find.text('Betania'), findsOneWidget);
      expect(find.text('Itambe'), findsOneWidget);
      expect(find.text('Piracanjuba'), findsOneWidget);
      // Diz o EFEITO da escolha, nao so a contagem.
      expect(
        find.textContaining('mais mercados atendem sua lista'),
        findsOneWidget,
      );
    });

    testWidgets('desmarcar uma marca e confirmar muda o detalhe da linha',
        (tester) async {
      await abrirAListaComClasse(tester);
      await tester.tap(find.text('3 marcas'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Piracanjuba'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Pronto'));
      await tester.pumpAndSettle();

      // Mostra QUAIS quando o usuario restringiu: o numero sozinho esconderia
      // a escolha dele, que e a informacao que muda o resultado.
      expect(find.text('Betania e Itambe (2 de 3)'), findsOneWidget);
    });

    testWidgets('fechar sem confirmar nao muda nada', (tester) async {
      await abrirAListaComClasse(tester);
      await tester.tap(find.text('3 marcas'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Piracanjuba'));
      await tester.pumpAndSettle();
      // Fecha a folha pela area de fora, sem tocar em "Pronto".
      await tester.tapAt(const Offset(10, 10));
      await tester.pumpAndSettle();

      // Fechar nao e aceitar o que estava marcado na hora, e tratar como igual
      // gravaria uma escolha que a pessoa nao fez.
      expect(find.text('3 marcas'), findsOneWidget);
    });

    testWidgets('a ultima marca marcada nao pode ser desmarcada',
        (tester) async {
      await abrirAListaComClasse(tester);
      await tester.tap(find.text('3 marcas'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Piracanjuba'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Itambe'));
      await tester.pumpAndSettle();

      // Conjunto aceito vazio significaria "aceito nenhuma marca", que o
      // servidor recusa com 400. Desabilitar diz a regra no lugar onde ela
      // vale, antes de a pessoa errar — em vez de uma caixa de erro para um
      // toque numa caixinha.
      final ultima = tester.widget<CheckboxListTile>(
        find.ancestor(
          of: find.text('Betania'),
          matching: find.byType(CheckboxListTile),
        ),
      );
      expect(ultima.value, isTrue);
      expect(ultima.onChanged, isNull);

      expect(
        find.textContaining('menos mercados vão ter este item'),
        findsOneWidget,
      );
    });
  });
}
