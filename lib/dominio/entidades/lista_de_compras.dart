import 'chave_da_lista.dart';
import 'classe_de_produto.dart';
import 'produto.dart';

/// Um item da lista e quanto dele se quer comprar.
///
/// MUDOU EM 10/11: carregava um `Produto` e passou a carregar uma
/// [ChaveDaLista], que e um SKU ou uma classe (ADR-013). O `produto` continua
/// acessivel, agora como NULO no modo classe — e nulo porque ali nao existe um
/// produto: existe um conjunto de marcas aceitas, e qual delas sera comprada e
/// resposta do servidor, por mercado, nao da lista.
class ItemDaLista {
  const ItemDaLista({required this.chave, required this.quantidade})
      : assert(quantidade > 0, 'quantidade tem de ser positiva');

  ItemDaLista.deProduto(Produto produto, {this.quantidade = 1})
      : chave = ItemPorSku(produto),
        assert(quantidade > 0, 'quantidade tem de ser positiva');

  final ChaveDaLista chave;
  final int quantidade;

  /// Atalho para os dois usos mais comuns, que antes eram campos.
  String get id => chave.id;

  String get rotulo => chave.rotulo;

  /// O produto, SO no modo SKU. Nulo em modo classe — ver o comentario da
  /// classe. Quem precisa de texto para a tela usa `rotulo`, que funciona nos
  /// dois modos; quem precisa do produto de verdade (a busca, ao marcar o que
  /// ja esta na lista) esta falando de SKU e pode conviver com o nulo.
  Produto? get produto => switch (chave) {
        ItemPorSku(:final produto) => produto,
        ItemPorClasse() => null,
      };

  ItemDaLista comQuantidade(int nova) =>
      ItemDaLista(chave: chave, quantidade: nova);

  ItemDaLista comChave(ChaveDaLista nova) =>
      ItemDaLista(chave: nova, quantidade: quantidade);
}

/// A lista de compras do usuario.
///
/// E imutavel: cada operacao devolve uma lista nova. Isso custa uma copia de
/// uma lista de poucas dezenas de itens e elimina uma classe inteira de bug —
/// a tela que guardou uma referencia e continua vendo o estado antigo. Quem
/// muda o estado e o controlador, num lugar so.
///
/// A IDENTIDADE DO ITEM E `chave.id`, UM TEXTO, e nao mais o GTIN. Classe nao
/// tem GTIN, e o slug e o que o servidor recebe e devolve como `chaveId`. Nao e
/// a propria chave porque a de classe carrega o conjunto de marcas aceitas:
/// desmarcar uma marca mudaria a igualdade e o mesmo item passaria a ser dois.
/// E a mesma razao pela qual o backend indexa os mapas por `id()`.
class ListaDeCompras {
  const ListaDeCompras(this._itens);

  const ListaDeCompras.vazia() : _itens = const <ItemDaLista>[];

  final List<ItemDaLista> _itens;

  List<ItemDaLista> get itens => List.unmodifiable(_itens);

  bool get estaVazia => _itens.isEmpty;

  int get quantidadeDeProdutos => _itens.length;

  bool contem(String id) => _itens.any((item) => item.id == id);

  /// Para quem tem um GTIN em maos — a busca de produtos. Um GTIN nunca casa
  /// com um item de classe, mesmo que a classe aceite aquele GTIN: o que esta
  /// na lista e a classe, e somar quantidade nela por causa de um toque num
  /// produto diria que o usuario pediu outra coisa.
  bool contemGtin(int gtin) => contem('$gtin');

  /// Adiciona um produto, ou soma a quantidade se ele ja estiver na lista.
  /// Adicionar duas vezes a mesma chave nunca cria duas linhas: o servidor
  /// deduplica por id e a completude sairia errada.
  ListaDeCompras adicionar(Produto produto, {int quantidade = 1}) =>
      adicionarChave(ItemPorSku(produto), quantidade: quantidade);

  /// Adiciona uma classe. `aceitos` ausente significa todas as marcas, que e o
  /// padrao da ADR-013 2.1 — exigir curadoria antes do primeiro resultado
  /// destruiria o valor do app.
  ListaDeCompras adicionarClasse(
    ClasseDeProduto classe, {
    Set<int>? aceitos,
    int quantidade = 1,
  }) =>
      adicionarChave(
        ItemPorClasse(classe, aceitos: aceitos),
        quantidade: quantidade,
      );

  ListaDeCompras adicionarChave(ChaveDaLista chave, {int quantidade = 1}) {
    if (contem(chave.id)) {
      return _mapear(
        chave.id,
        (item) => item.comQuantidade(item.quantidade + quantidade),
      );
    }
    return ListaDeCompras(
      [..._itens, ItemDaLista(chave: chave, quantidade: quantidade)],
    );
  }

  ListaDeCompras remover(String id) => ListaDeCompras(
        _itens.where((item) => item.id != id).toList(),
      );

  /// Quantidade zero remove o item: e o fim natural de apertar "menos".
  ListaDeCompras alterarQuantidade(String id, int nova) {
    if (nova <= 0) return remover(id);
    return _mapear(id, (item) => item.comQuantidade(nova));
  }

  /// Troca as marcas aceitas de um item de classe.
  ///
  /// Conjunto vazio e IGNORADO em vez de recusado ou de virar "todas". Vazio
  /// chega aqui quando o usuario desmarca a ultima marca na folha, e as tres
  /// saidas possiveis sao: recusar com erro (uma caixa de erro para um toque
  /// numa caixinha), tratar como "todas" (o oposto do que ele acabou de fazer),
  /// ou nao mudar nada — a ultima e a unica que nao surpreende. A folha de
  /// marcas desabilita a ultima caixa marcada, entao isto e a segunda linha de
  /// defesa, nao a interface.
  ListaDeCompras restringirMarcas(String id, Set<int> aceitos) {
    if (aceitos.isEmpty) return this;
    return _mapear(id, (item) {
      final chave = item.chave;
      if (chave is! ItemPorClasse) return item;
      return item.comChave(chave.comMarcas(aceitos));
    });
  }

  /// Rotulo de EXIBICAO do item de um id que a lista contem.
  ///
  /// Devolve `chave.rotulo`, que e caixa de nome no modo SKU e o rotulo escrito
  /// a mao no modo classe. Chamava-se `descricaoDe` e devolvia `produto.rotulo`
  /// — o nome prometia a descricao crua e entregava o rotulo, e o teste foi
  /// escrito contra o nome em vez do comportamento.
  String? rotuloDe(String id) {
    for (final item in _itens) {
      if (item.id == id) return item.rotulo;
    }
    return null;
  }

  /// O item de um id, para quem precisa da chave inteira — a folha de marcas.
  ItemDaLista? itemDe(String id) {
    for (final item in _itens) {
      if (item.id == id) return item;
    }
    return null;
  }

  ListaDeCompras _mapear(String id, ItemDaLista Function(ItemDaLista) muda) =>
      ListaDeCompras([
        for (final item in _itens)
          if (item.id == id) muda(item) else item,
      ]);
}
