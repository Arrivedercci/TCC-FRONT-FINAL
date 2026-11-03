import '../../dominio/entidades/lista_de_compras.dart';
import 'produto_dto.dart';

/// Traducao entre a lista e o JSON guardado no aparelho.
///
/// O produto usa o MESMO formato que a API manda (`ProdutoDto`), e nao um
/// formato proprio: dois formatos para a mesma entidade divergiriam na
/// primeira vez que um campo entrasse, e o que foi gravado ontem precisa
/// continuar legivel amanha.
abstract final class ListaDto {
  static Map<String, Object?> paraJson(ListaDeCompras lista) => {
        'itens': [
          for (final item in lista.itens)
            {
              'produto': ProdutoDto.paraJson(item.produto),
              'quantidade': item.quantidade,
            },
        ],
      };

  static ListaDeCompras doJson(Map<String, Object?> json) {
    final itens = json['itens'];
    if (itens is! List) return const ListaDeCompras.vazia();

    var lista = const ListaDeCompras.vazia();
    for (final bruto in itens) {
      if (bruto is! Map<String, Object?>) continue;
      final produto = bruto['produto'];
      final quantidade = bruto['quantidade'];
      if (produto is! Map<String, Object?> || quantidade is! int) continue;
      if (quantidade <= 0) continue;
      try {
        lista = lista.adicionar(
          ProdutoDto.doJson(produto),
          quantidade: quantidade,
        );
      } on FormatException {
        // Um item ilegivel derruba so ele. Deixar a excecao subir faria a
        // pessoa perder a lista inteira por causa de uma linha.
        continue;
      }
    }
    return lista;
  }
}
