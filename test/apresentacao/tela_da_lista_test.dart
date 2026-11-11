import 'package:flutter_test/flutter_test.dart';
import 'package:mercador_app/app/dependencias.dart';
import 'package:mercador_app/app/mercador_app.dart';
import 'package:mercador_app/core/erros.dart';
import 'package:mercador_app/core/resultado.dart';
import 'package:mercador_app/dominio/entidades/localizacao.dart';
import 'package:mercador_app/dominio/entidades/classe_de_produto.dart';
import 'package:mercador_app/dominio/entidades/comparacoes_bwm.dart';
import 'package:mercador_app/dominio/entidades/lista_de_compras.dart';
import 'package:mercador_app/dominio/entidades/origem_sugerida.dart';
import 'package:mercador_app/dominio/entidades/pesos_elicitados.dart';
import 'package:mercador_app/dominio/entidades/pedido_de_recomendacao.dart';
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

/// Dubles que nunca tocam a rede nem o disco.
///
/// Que este teste exista sem subir servidor, sem HTTP, sem GPS e sem
/// armazenamento e a prova de que a inversao de dependencia funcionou:
/// `Dependencias.de` aceita qualquer implementacao dos OITO contratos, e
/// nenhuma tela sabe a diferenca. O setimo e o deposito de prioridades — e por
/// ele que a tela inicial afirma de quem sao os pesos do ranking. O OITAVO,
/// de 10/11, e o catalogo de classes (ADR-013): a busca passou a oferecer
/// classes e produtos sem classe, e nenhuma tela sabe que sao dois endpoints.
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

class _SemOrigens implements RepositorioDeOrigens {
  @override
  Future<Resultado<List<OrigemSugerida>>> listar() async =>
      const Sucesso(<OrigemSugerida>[]);
}

class _SemPesos implements RepositorioDePesos {
  @override
  Future<Resultado<PesosElicitados>> elicitar(ComparacoesBwm comparacoes) async =>
      const Falha(SemConexao());
}

class _SemDeposito implements DepositoDaLista {
  @override
  Future<ListaDeCompras> ler() async => const ListaDeCompras.vazia();

  @override
  Future<void> gravar(ListaDeCompras lista) async {}
}

/// Aparelho com o que o teste mandar nele. Comeca sem prioridades guardadas,
/// que e o estado de quem abre o app pela primeira vez.
class _PrioridadesEmMemoria implements DepositoDePrioridades {
  _PrioridadesEmMemoria([this._guardado = const PrioridadesPadrao()]);

  Prioridades _guardado;

  @override
  Future<Resultado<Prioridades>> carregar() async => Sucesso(_guardado);

  @override
  Future<Resultado<Prioridades>> salvar(
    PrioridadesPersonalizadas prioridades,
  ) async {
    _guardado = prioridades;
    return Sucesso(prioridades);
  }

  @override
  Future<Resultado<Prioridades>> limpar() async {
    _guardado = const PrioridadesPadrao();
    return const Sucesso(PrioridadesPadrao());
  }
}

PrioridadesPersonalizadas _prioridadesGuardadas() => PrioridadesPersonalizadas(
      respostas: ComparacoesBwm(
        melhor: Criterio.completude,
        pior: Criterio.distancia,
        melhorSobreMedio: 3,
        melhorSobrePior: 5,
        medioSobrePior: 3,
      ),
      elicitados: const PesosElicitados(
        pesos: Pesos(preco: 0.25, distancia: 0.15, completude: 0.6),
        xi: 0.0888,
        ordemPreservada: true,
        mereceRevisao: false,
      ),
      elicitadasEm: DateTime(2026, 10, 1),
    );

Dependencias _dependenciasDeTeste({Prioridades? prioridades}) =>
    Dependencias.de(
      produtos: _SemProdutos(),
      classes: _SemClasses(),
      recomendacoes: _SemRecomendacoes(),
      localizacao: _LocalizacaoFixa(),
      origens: _SemOrigens(),
      pesos: _SemPesos(),
      depositoDaLista: _SemDeposito(),
      depositoDePrioridades: _PrioridadesEmMemoria(
        prioridades ?? const PrioridadesPadrao(),
      ),
    );

void main() {
  testWidgets('a lista comeca vazia e o botao de consulta fica desligado',
      (tester) async {
    await tester.pumpWidget(MercadorApp(dependencias: _dependenciasDeTeste()));
    await tester.pump();

    expect(find.text('Minha lista'), findsOneWidget);
    expect(find.textContaining('Monte sua lista'), findsOneWidget);
    expect(find.text('Buscar produto'), findsOneWidget);

    // Consultar com lista vazia so renderia erro do servidor. A garantia que
    // importa e comportamental: tocar o botao nao leva a lugar nenhum.
    // Afirmar isso, em vez de `onPressed == null`, deixa o teste indiferente
    // a qual classe o botao constroi por dentro — foi justamente o que
    // quebrou quando ele usava FilledButton.icon.
    expect(find.text('Ver mercados'), findsOneWidget);
    await tester.tap(find.text('Ver mercados'), warnIfMissed: false);
    await tester.pumpAndSettle();

    expect(find.text('Onde você está'), findsNothing);
    expect(find.text('Minha lista'), findsOneWidget);
  });

  testWidgets('o atalho de busca abre a tela de busca', (tester) async {
    await tester.pumpWidget(MercadorApp(dependencias: _dependenciasDeTeste()));
    await tester.pump();

    await tester.tap(find.text('Buscar produto'));
    await tester.pumpAndSettle();

    expect(find.textContaining('Digite ao menos duas letras'), findsOneWidget);
  });

  testWidgets('sem nada guardado, a tela inicial diz que os pesos sao os padrao',
      (tester) async {
    await tester.pumpWidget(MercadorApp(dependencias: _dependenciasDeTeste()));
    await tester.pumpAndSettle();

    expect(find.text('Usando as prioridades padrão'), findsOneWidget);
    expect(find.text('elicitadas com o autor do trabalho'), findsOneWidget);
    expect(find.text('Usando suas prioridades'), findsNothing);
  });

  testWidgets(
      'com prioridades guardadas, a tela inicial diz que sao as do usuario',
      (tester) async {
    await tester.pumpWidget(
      MercadorApp(
        dependencias: _dependenciasDeTeste(
          prioridades: _prioridadesGuardadas(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Usando suas prioridades'), findsOneWidget);
    // O limite precisa estar na tela, nao so no codigo: nao ha conta, nao ha
    // sincronizacao, e quem trocar de aparelho nao leva isto.
    expect(find.text('salvas só neste aparelho'), findsOneWidget);
    expect(find.text('Usando as prioridades padrão'), findsNothing);
  });

  testWidgets('a faixa de prioridades abre a tela de prioridades',
      (tester) async {
    await tester.pumpWidget(MercadorApp(dependencias: _dependenciasDeTeste()));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Usando as prioridades padrão'));
    await tester.pumpAndSettle();

    expect(find.text('Minhas prioridades'), findsOneWidget);
    expect(find.textContaining('Qual é o MAIS importante'), findsOneWidget);
  });
}
