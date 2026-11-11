import '../../core/erros.dart';
import '../../core/resultado.dart';
import '../entidades/classe_de_produto.dart';
import '../entidades/produto.dart';
import '../repositorios/repositorio_de_classes.dart';
import '../repositorios/repositorio_de_produtos.dart';

/// O que uma busca devolve: classes e produtos sem classe.
///
/// A especificacao (classe-de-produto.md 8) dizia que "os resultados passam a
/// ser classes" e que "o SKU unico vira uma escolha dentro da classe, nao um
/// resultado separado". ISSO NAO E IMPLEMENTAVEL como escrito: cinco GTINs do
/// catalogo nao estao em classe nenhuma — sao exclusoes de curadoria
/// (apresentacao, patamar de preco, sem ganho de cobertura) —, e um GTIN
/// excluido da classe nao tem classe de onde ser escolhido. Devolver so classes
/// os tornaria inalcancaveis no app, e a exclusao foi decisao sobre
/// SUBSTITUIBILIDADE, nao sobre o produto existir: quem quiser a manteiga em
/// lata continua podendo comprar.
///
/// Entao sao duas secoes rotuladas: classes primeiro, avulsos depois.
class ResultadoDaBusca {
  const ResultadoDaBusca({required this.classes, required this.avulsos});

  const ResultadoDaBusca.vazio()
      : classes = const [],
        avulsos = const [];

  final List<ClasseDeProduto> classes;

  /// Produtos que NAO pertencem a nenhuma das classes devolvidas. O produto que
  /// pertence a uma classe presente e omitido daqui: ali ele e uma marca, e
  /// aparece como membro — que e a parte da especificacao que vale.
  final List<Produto> avulsos;

  bool get estaVazio => classes.isEmpty && avulsos.isEmpty;

  int get total => classes.length + avulsos.length;
}

/// Busca classes e produtos por texto livre, numa chamada do ponto de vista de
/// quem usa.
///
/// As duas consultas vao JUNTAS (`Future.wait`) e nao em sequencia: sao
/// independentes, e encadea-las dobraria a latencia percebida a cada tecla.
///
/// Falha de uma das duas NAO derruba a busca, e isso e deliberado. Se
/// `/api/classes` cair, continuar mostrando produtos e um app degradado;
/// mostrar erro seria um app quebrado por causa de um recurso que o usuario
/// talvez nem va usar. So quando AS DUAS falham e que ha erro a mostrar, e ele
/// e o da busca de produtos, que e a mais antiga e a que o usuario reconhece.
class BuscarNoCatalogo {
  const BuscarNoCatalogo(this._produtos, this._classes);

  /// A MESMA regra de `BuscarProdutos`, e nao uma por endpoint.
  ///
  /// Para produto, dois caracteres e o minimo para o trigrama ter o que
  /// comparar. Para classe, que o servidor busca com ILIKE sobre dez linhas,
  /// um caractere funcionaria — mas um minimo diferente por secao faria a tela
  /// mostrar classes a partir da primeira letra e produtos a partir da segunda,
  /// e a lista saltaria enquanto a pessoa digita. Uma regra so, pelo mais
  /// restritivo.
  static const int tamanhoMinimoDoTermo = 2;

  final RepositorioDeProdutos _produtos;
  final RepositorioDeClasses _classes;

  Future<Resultado<ResultadoDaBusca>> call(String termo) async {
    final limpo = termo.trim();
    if (limpo.length < tamanhoMinimoDoTermo) {
      return const Falha(EntradaInvalida('Digite ao menos duas letras.'));
    }

    // As duas chamadas PARTEM antes de qualquer await, logo correm juntas; o
    // await separado existe para cada resultado chegar com o tipo exato.
    // `Future.wait` de dois tipos diferentes devolve a lista no supertipo
    // comum e obrigaria dois casts — e cast e onde o compilador para de
    // ajudar, com `strict-casts` ligado ou sem ele.
    final futuroDeClasses = _classes.buscarPorTermo(limpo);
    final futuroDeProdutos = _produtos.buscarPorTermo(limpo);
    final deClasses = await futuroDeClasses;
    final deProdutos = await futuroDeProdutos;

    final classes = switch (deClasses) {
      Sucesso(:final valor) => valor.where((c) => c.temMembros).toList(),
      Falha() => const <ClasseDeProduto>[],
    };

    switch (deProdutos) {
      case Falha(:final erro):
        // Produtos falharam. Se classes tambem, nao ha nada a mostrar.
        if (deClasses is Falha) return Falha(erro);
        return Sucesso(
          ResultadoDaBusca(classes: classes, avulsos: const []),
        );
      case Sucesso(:final valor):
        final jaEmClasse = <int>{for (final c in classes) ...c.todosOsGtins};
        return Sucesso(
          ResultadoDaBusca(
            classes: classes,
            avulsos: [
              for (final p in valor)
                if (!jaEmClasse.contains(p.gtin)) p,
            ],
          ),
        );
    }
  }
}
