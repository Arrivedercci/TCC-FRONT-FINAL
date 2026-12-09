import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../dominio/entidades/chave_da_lista.dart';
import '../../dominio/entidades/classe_de_produto.dart';
import '../../dominio/entidades/lista_de_compras.dart';
import '../../dominio/entidades/produto.dart';
import '../../dominio/repositorios/deposito_da_lista.dart';

/// Dono da lista de compras.
///
/// Nao fala com a rede e nao conhece caso de uso nenhum: a lista e estado
/// local puro. Manter isso separado do controlador de recomendacao e o que
/// permite mexer na lista sem disparar consulta, e reconsultar sem remontar
/// a lista.
///
/// MUDOU EM 10/11: os metodos passaram a receber `String id` em vez de
/// `int gtin`, porque classe nao tem GTIN (ADR-013). `contemGtin` existe para
/// a busca de produtos, que legitimamente tem um GTIN em maos.
class ControladorDaLista extends ChangeNotifier {
  ControladorDaLista({required DepositoDaLista deposito})
      : _deposito = deposito;

  final DepositoDaLista _deposito;

  ListaDeCompras _lista = const ListaDeCompras.vazia();

  ListaDeCompras get lista => _lista;

  List<ItemDaLista> get itens => _lista.itens;

  bool get estaVazia => _lista.estaVazia;

  int get quantidadeDeProdutos => _lista.quantidadeDeProdutos;

  bool contem(String id) => _lista.contem(id);

  bool contemGtin(int gtin) => _lista.contemGtin(gtin);

  bool contemClasse(String slug) => _lista.contem(slug);

  ItemDaLista? itemDe(String id) => _lista.itemDe(id);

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

  /// Adiciona uma classe com TODAS as marcas aceitas, que e o padrao da
  /// ADR-013 2.1. Quem quiser restringir abre o item depois.
  void adicionarClasse(
    ClasseDeProduto classe, {
    Set<int>? aceitos,
    int quantidade = 1,
  }) =>
      _substituir(
        _lista.adicionarClasse(
          classe,
          aceitos: aceitos,
          quantidade: quantidade,
        ),
      );

  void adicionarChave(ChaveDaLista chave, {int quantidade = 1}) =>
      _substituir(_lista.adicionarChave(chave, quantidade: quantidade));

  void remover(String id) => _substituir(_lista.remover(id));

  void alterarQuantidade(String id, int nova) =>
      _substituir(_lista.alterarQuantidade(id, nova));

  /// Troca as marcas aceitas de um item de classe. Conjunto vazio nao muda
  /// nada — ver `ListaDeCompras.restringirMarcas`.
  void restringirMarcas(String id, Set<int> aceitos) =>
      _substituir(_lista.restringirMarcas(id, aceitos));

  /// Troca o retrato guardado das classes pelo catalogo atual.
  ///
  /// Recebe DADO PRONTO, um mapa de classes, e nao um caso de uso: este
  /// controlador continua sem falar com a rede e sem conhecer caso de uso
  /// nenhum. Quem busca o catalogo e a raiz de composicao, na abertura.
  ///
  /// Aplicado sobre a lista CORRENTE e nao sobre a que foi restaurada: entre a
  /// leitura do disco e a resposta do servidor a pessoa pode ter mexido na
  /// lista, e substitui-la inteira apagaria o que ela acabou de fazer.
  void atualizarClasses(Map<String, ClasseDeProduto> porSlug) =>
      _substituir(_lista.atualizarClasses(porSlug));

  void aumentar(String id) {
    final atual = _quantidadeDe(id);
    if (atual != null) alterarQuantidade(id, atual + 1);
  }

  void diminuir(String id) {
    final atual = _quantidadeDe(id);
    if (atual != null) alterarQuantidade(id, atual - 1);
  }

  int? _quantidadeDe(String id) => _lista.itemDe(id)?.quantidade;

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
