import 'classe_de_produto.dart';
import 'produto.dart';

/// O que identifica um item da lista: um SKU ou uma classe (ADR-013 4).
///
/// Espelha de proposito o `ChaveDeItem` selado do backend, e pela mesma razao:
/// imputacao, completude e faltantes sao o mesmo algoritmo nos dois modos, e so
/// muda quem identifica o item. O que ESTE tipo acrescenta e a camada de
/// exibicao — `rotulo` e `detalhe` —, porque no app a chave e tambem o que a
/// linha da lista desenha.
///
/// A identidade e `id`, um `String`, e nao o GTIN: classe nao tem GTIN. E nao e
/// a propria chave, porque a chave de classe carrega um `Set` de marcas aceitas
/// e portanto muda de igualdade quando o usuario desmarca uma — dois itens que
/// deveriam ser o mesmo passariam a ser dois. Foi exatamente o cuidado tomado
/// no backend ao indexar os mapas por `id()`.
sealed class ChaveDaLista {
  const ChaveDaLista();

  /// GTIN em texto, ou o slug da classe. Igual ao `chaveId` do servidor.
  String get id;

  /// O nome que a tela mostra.
  String get rotulo;

  /// A segunda linha: marca e embalagem, ou o resumo das marcas aceitas.
  /// Vazia quando nao ha o que dizer — a tela omite em vez de abrir espaco.
  String get detalhe;

  /// As marcas que este item aceita. Um elemento no modo SKU; o conjunto
  /// aceito no modo classe. NUNCA vazio.
  Set<int> get gtinsAceitos;

  /// Se o usuario pode escolher marcas neste item. Falso no modo SKU: ali ele
  /// escolheu um produto, nao uma classe, e oferecer "1 marca" para desmarcar
  /// seria oferecer a opcao de esvaziar o proprio item.
  bool get aceitaEscolhaDeMarca;
}

/// Um produto especifico. E o caso limite da classe: conjunto aceito com um
/// elemento (ADR-013 2).
final class ItemPorSku extends ChaveDaLista {
  const ItemPorSku(this.produto);

  final Produto produto;

  @override
  String get id => '${produto.gtin}';

  @override
  String get rotulo => produto.rotulo;

  @override
  String get detalhe => produto.detalhe;

  @override
  Set<int> get gtinsAceitos => {produto.gtin};

  @override
  bool get aceitaEscolhaDeMarca => false;
}

/// Uma classe, com as marcas que o usuario aceita.
///
/// O conjunto aceito e validado no construtor: vazio seria "aceito nenhuma
/// marca", que nao e consulta que faca sentido, e o servidor recusa com 400
/// (`isConjuntoAceitoCoerente`). Recusar aqui transforma um erro de rede num
/// erro de programacao, que aparece em teste em vez de no aparelho do usuario.
final class ItemPorClasse extends ChaveDaLista {
  ItemPorClasse(this.classe, {Set<int>? aceitos})
      : gtinsAceitos = Set.unmodifiable(
          (aceitos == null || aceitos.isEmpty)
              ? classe.todosOsGtins
              : aceitos.where(classe.todosOsGtins.contains),
        ) {
    assert(
      classe.temMembros,
      'classe sem membro na base nao pode entrar na lista: '
      'o servidor recusaria com 400 (classe-de-produto.md 7.1)',
    );
    assert(
      gtinsAceitos.isNotEmpty,
      'conjunto aceito vazio: nenhum dos GTINs informados pertence a classe',
    );
  }

  final ClasseDeProduto classe;

  @override
  final Set<int> gtinsAceitos;

  @override
  String get id => classe.slug;

  @override
  String get rotulo => classe.rotulo;

  /// Mostra o numero de marcas quando todas valem, e QUAIS quando o usuario
  /// restringiu. O numero sozinho esconderia a escolha dele, que e a
  /// informacao que muda o resultado.
  @override
  String get detalhe => aceitaTodas
      ? classe.resumoDeMarcas
      : '${classe.descricaoDasMarcas(gtinsAceitos)} '
          '(${gtinsAceitos.length} de ${classe.membros.length})';

  @override
  bool get aceitaEscolhaDeMarca => classe.membros.length > 1;

  bool get aceitaTodas => gtinsAceitos.length == classe.membros.length;

  /// Nova chave com outro conjunto aceito. A chave e imutavel, como a lista.
  ItemPorClasse comMarcas(Set<int> aceitos) =>
      ItemPorClasse(classe, aceitos: aceitos);
}
