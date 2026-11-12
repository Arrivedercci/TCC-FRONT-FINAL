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

const _leite = Produto(gtin: 7898403782387, descricao: 'LEITE BETANIA 1L');

/// Bairros de verdade da base, para a tela ficar com a altura que ela tem em
/// uso: o paragrafo de tres linhas sobre a origem aproximada so aparece quando
/// a lista chega, e era ele que empurrava o rodape para fora da tela.
const _bairros = [
  OrigemSugerida(
    bairro: 'IMBUI',
    coordenada: Coordenada(latitude: -12.96, longitude: -38.43),
    mercados: 19,
  ),
  OrigemSugerida(
    bairro: 'BOCA DO RIO',
    coordenada: Coordenada(latitude: -12.95, longitude: -38.42),
    mercados: 12,
  ),
  OrigemSugerida(
    bairro: 'COSTA AZUL',
    coordenada: Coordenada(latitude: -12.97, longitude: -38.44),
    mercados: 7,
  ),
];

/// O texto do aviso de privacidade (ADR-008), ultimo bloco rolavel da tela.
const _fimDoConteudo = 'Sua localização não é guardada';

class _SemProdutos implements RepositorioDeProdutos {
  @override
  Future<Resultado<List<Produto>>> buscarPorTermo(String termo) async =>
      const Sucesso([]);
}

class _SemClasses implements RepositorioDeClasses {
  @override
  Future<Resultado<List<ClasseDeProduto>>> buscarPorTermo(
    String termo,
  ) async =>
      const Sucesso([]);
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

class _ComOrigens implements RepositorioDeOrigens {
  @override
  Future<Resultado<List<OrigemSugerida>>> listar() async =>
      const Sucesso(_bairros);
}

class _SemPesos implements RepositorioDePesos {
  @override
  Future<Resultado<PesosElicitados>> elicitar(
    ComparacoesBwm comparacoes,
  ) async =>
      const Falha(SemConexao());
}

/// A tela de localizacao so e alcancavel com a lista cheia.
class _ListaComUmItem implements DepositoDaLista {
  @override
  Future<ListaDeCompras> ler() async =>
      const ListaDeCompras.vazia().adicionar(_leite);

  @override
  Future<void> gravar(ListaDeCompras lista) async {}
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

Dependencias _dependencias() => Dependencias.de(
      produtos: _SemProdutos(),
      classes: _SemClasses(),
      recomendacoes: _SemRecomendacoes(),
      localizacao: _LocalizacaoFixa(),
      origens: _ComOrigens(),
      pesos: _SemPesos(),
      depositoDaLista: _ListaComUmItem(),
      depositoDePrioridades: _SemPrioridades(),
    );

/// Sobe o app e vai da lista para a tela de localizacao.
Future<void> abrirLocalizacao(WidgetTester tester) async {
  await tester.pumpWidget(MercadorApp(dependencias: _dependencias()));
  await tester.pumpAndSettle();

  await tester.tap(find.text('Ver mercados'));
  await tester.pumpAndSettle();
}

/// Escolhe o primeiro bairro no seletor.
Future<void> escolherPrimeiroBairro(WidgetTester tester) async {
  await tester.tap(find.text('Selecione o bairro'));
  await tester.pumpAndSettle();

  final primeiro = _bairros.first;
  await tester.tap(
    find.text('${primeiro.rotulo} · ${primeiro.detalhe}').last,
  );
  await tester.pumpAndSettle();
}

void main() {
  /// Tela curta de proposito: e o caso em que o defeito aparecia. Numa janela
  /// alta o conteudo cabia e nada parecia errado — foi por isso que ele
  /// sobreviveu a todos os testes anteriores.
  setUp(() {
    final tela = TestWidgetsFlutterBinding.instance.platformDispatcher.views
        .first;
    tela.physicalSize = const Size(400, 500);
    tela.devicePixelRatio = 1.0;
  });

  tearDown(() {
    final tela = TestWidgetsFlutterBinding.instance.platformDispatcher.views
        .first;
    tela.resetPhysicalSize();
    tela.resetDevicePixelRatio();
  });

  testWidgets('a tela de localização tem área rolável', (tester) async {
    await abrirLocalizacao(tester);

    expect(find.text('Onde você está'), findsOneWidget);
    // A asserticao que trava o defeito: antes da correcao esta era a unica
    // tela do app sem nenhum widget de scroll, e isto dava zero.
    expect(find.byType(Scrollable), findsWidgets);
  });

  testWidgets('o conteúdo rola até o fim sem estourar a tela',
      (tester) async {
    await abrirLocalizacao(tester);

    await tester.scrollUntilVisible(find.textContaining(_fimDoConteudo), 120);
    await tester.pumpAndSettle();

    expect(find.textContaining(_fimDoConteudo), findsOneWidget);
    // Sem scroll, o Column estouraria o RenderFlex e a excecao apareceria
    // aqui em vez de o conteudo rolar.
    expect(tester.takeException(), isNull);
  });

  testWidgets('o rodapé fica visível sem rolar: é a ação principal',
      (tester) async {
    await abrirLocalizacao(tester);

    // Rodape fixo, fora da area que rola: uma acao principal que exige rolar
    // para ser encontrada e uma acao escondida.
    expect(find.text('Ver mercados'), findsOneWidget);

    await tester.tap(find.text('Usar minha localização'));
    await tester.pumpAndSettle();

    expect(find.text('Localização obtida'), findsOneWidget);
    expect(find.text('Ver mercados'), findsOneWidget);
  });

  testWidgets('depois de escolher o bairro a tela continua rolando',
      (tester) async {
    await abrirLocalizacao(tester);
    await escolherPrimeiroBairro(tester);

    // O cenario exato do relato: "perde a capacidade de scroll apos
    // selecionar a localizacao".
    expect(find.byType(Scrollable), findsWidgets);

    await tester.scrollUntilVisible(find.textContaining(_fimDoConteudo), 120);
    await tester.pumpAndSettle();

    expect(find.textContaining(_fimDoConteudo), findsOneWidget);
    expect(find.text('Ver mercados'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
