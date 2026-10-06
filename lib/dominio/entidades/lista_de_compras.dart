import 'produto.dart';

/// Um produto e quanto dele se quer comprar.
class ItemDaLista {
  ItemDaLista({required this.produto, required this.quantidade})
      : assert(quantidade > 0, 'quantidade tem de ser positiva');

  final Produto produto;
  final int quantidade;

  ItemDaLista comQuantidade(int nova) =>
      ItemDaLista(produto: produto, quantidade: nova);
}

/// A lista de compras do usuario.
///
/// E imutavel: cada operacao devolve uma lista nova. Isso custa uma copia de
/// uma lista de poucas dezenas de itens e elimina uma classe inteira de bug —
/// a tela que guardou uma referencia e continua vendo o estado antigo. Quem
/// muda o estado e o controlador, num lugar so.
class ListaDeCompras {
  const ListaDeCompras(this._itens);

  const ListaDeCompras.vazia() : _itens = const <ItemDaLista>[];

  final List<ItemDaLista> _itens;

  List<ItemDaLista> get itens => List.unmodifiable(_itens);

  bool get estaVazia => _itens.isEmpty;

  int get quantidadeDeProdutos => _itens.length;

  bool contem(int gtin) => _itens.any((item) => item.produto.gtin == gtin);

  /// Adiciona o produto, ou soma a quantidade se ele ja estiver na lista.
  /// Adicionar duas vezes o mesmo GTIN nunca cria duas linhas: o servidor
  /// trataria como dois itens distintos e a completude sairia errada.
  ListaDeCompras adicionar(Produto produto, {int quantidade = 1}) {
    if (contem(produto.gtin)) {
      return _mapear(
        produto.gtin,
        (item) => item.comQuantidade(item.quantidade + quantidade),
      );
    }
    return ListaDeCompras(
      [..._itens, ItemDaLista(produto: produto, quantidade: quantidade)],
    );
  }

  ListaDeCompras remover(int gtin) => ListaDeCompras(
        _itens.where((item) => item.produto.gtin != gtin).toList(),
      );

  /// Quantidade zero remove o item: e o fim natural de apertar "menos".
  ListaDeCompras alterarQuantidade(int gtin, int nova) {
    if (nova <= 0) return remover(gtin);
    return _mapear(gtin, (item) => item.comQuantidade(nova));
  }

  /// Nome do produto de um GTIN que a lista contem. A API devolve os itens
  /// faltantes so por GTIN; o nome esta aqui, porque a lista e do usuario.
  String? descricaoDe(int gtin) {
    for (final item in _itens) {
      if (item.produto.gtin == gtin) return item.produto.descricao;
    }
    return null;
  }

  ListaDeCompras _mapear(int gtin, ItemDaLista Function(ItemDaLista) muda) =>
      ListaDeCompras([
        for (final item in _itens)
          if (item.produto.gtin == gtin) muda(item) else item,
      ]);
}
