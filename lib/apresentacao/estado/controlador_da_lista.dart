import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../dominio/entidades/lista_de_compras.dart';
import '../../dominio/entidades/produto.dart';
import '../../dominio/repositorios/deposito_da_lista.dart';

/// Dono da lista de compras.
///
/// Nao fala com a rede e nao conhece caso de uso nenhum: a lista e estado
/// local puro. Manter isso separado do controlador de recomendacao e o que
/// permite mexer na lista sem disparar consulta, e reconsultar sem remontar
/// a lista.
class ControladorDaLista extends ChangeNotifier {
  ControladorDaLista({required DepositoDaLista deposito})
      : _deposito = deposito;

  final DepositoDaLista _deposito;

  ListaDeCompras _lista = const ListaDeCompras.vazia();

  ListaDeCompras get lista => _lista;

  List<ItemDaLista> get itens => _lista.itens;

  bool get estaVazia => _lista.estaVazia;

  int get quantidadeDeProdutos => _lista.quantidadeDeProdutos;

  bool contem(int gtin) => _lista.contem(gtin);

  /// Traz de volta a lista da sessao anterior. Chamado uma vez, na abertura.
  ///
  /// Comeca vazia e e preenchida depois, em vez de a tela esperar: o app abre
  /// imediatamente e a lista aparece quando chega. Numa lista guardada no
  /// proprio aparelho isso e questao de milissegundos, mas a tela nao fica
  /// refem do armazenamento.
  Future<void> restaurar() async {
    final guardada = await _deposito.ler();
    if (guardada.estaVazia) return;
    _lista = guardada;
    notifyListeners();
  }

  void adicionar(Produto produto, {int quantidade = 1}) =>
      _substituir(_lista.adicionar(produto, quantidade: quantidade));

  void remover(int gtin) => _substituir(_lista.remover(gtin));

  void alterarQuantidade(int gtin, int nova) =>
      _substituir(_lista.alterarQuantidade(gtin, nova));

  void aumentar(int gtin) {
    final atual = _quantidadeDe(gtin);
    if (atual != null) alterarQuantidade(gtin, atual + 1);
  }

  void diminuir(int gtin) {
    final atual = _quantidadeDe(gtin);
    if (atual != null) alterarQuantidade(gtin, atual - 1);
  }

  int? _quantidadeDe(int gtin) {
    for (final item in _lista.itens) {
      if (item.produto.gtin == gtin) return item.quantidade;
    }
    return null;
  }

  /// Notifica so quando a lista realmente mudou de identidade. Como a lista e
  /// imutavel, comparar referencias basta e evita reconstruir a tela a toa.
  void _substituir(ListaDeCompras nova) {
    if (identical(nova, _lista)) return;
    _lista = nova;
    notifyListeners();
    // Grava sem segurar a tela. Escrever e conveniencia: se falhar, a lista
    // desta sessao continua inteira e `gravar` ja absorveu o erro.
    unawaited(_deposito.gravar(_lista));
  }
}
