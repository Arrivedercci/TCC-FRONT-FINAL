import '../../dominio/entidades/chave_da_lista.dart';
import '../../dominio/entidades/classe_de_produto.dart';
import '../../dominio/entidades/lista_de_compras.dart';
import 'produto_dto.dart';

/// Traducao entre a lista e o JSON guardado no aparelho.
///
/// O produto usa o MESMO formato que a API manda (`ProdutoDto`), e nao um
/// formato proprio: dois formatos para a mesma entidade divergiriam na
/// primeira vez que um campo entrasse, e o que foi gravado ontem precisa
/// continuar legivel amanha.
///
/// MUDOU EM 10/11, E SEM VERSAO NOVA. O item agora tem duas formas, `produto`
/// ou `classe`, e a antiga continua sendo exatamente a de ontem: uma lista
/// gravada antes da V2 le sem nenhum tratamento especial, porque ela so tem
/// itens com `produto`. Versionar aqui seria anunciar uma quebra que nao
/// existe — e o `DepositoDePrioridades`, que SIM tem versao, tem porque la o
/// registro inteiro muda de significado se o esquema mudar.
abstract final class ListaDto {
  static Map<String, Object?> paraJson(ListaDeCompras lista) => {
        'itens': [
          for (final item in lista.itens)
            {
              ..._chave(item.chave),
              'quantidade': item.quantidade,
            },
        ],
      };

  /// As chaves do item, espalhadas no mapa dele com `...`.
  ///
  /// Tudo o que este metodo devolve fica NO NIVEL DO ITEM, ao lado de
  /// `quantidade` — inclusive `gtinsAceitos`, que e a escolha do USUARIO sobre
  /// o item e nao propriedade do catalogo. O mapa `classe` guarda a forma exata
  /// de `/api/classes`, que nao tem esse campo: e a mesma disciplina de
  /// `ProdutoDto`, que grava "o mesmo formato que a API manda" justamente para
  /// os dois nao divergirem.
  static Map<String, Object?> _chave(ChaveDaLista chave) => switch (chave) {
        ItemPorSku(:final produto) => {
            'produto': ProdutoDto.paraJson(produto),
          },
        ItemPorClasse(:final classe, :final gtinsAceitos) => {
            'classe': {
              'slug': classe.slug,
              'rotulo': classe.rotulo,
              'unidadeMedida': classe.unidadeMedida,
              'quantidadeEmbalagem': classe.quantidadeEmbalagem,
              'membros': [
                for (final m in classe.membros)
                  {
                    'gtin': '${m.gtin}',
                    'marca': m.marca,
                    // Gravada junto: sem ela, a lista restaurada depois de
                    // fechar o app volta com duas marcas de mesmo nome
                    // indistinguiveis — o problema que a apresentacao resolve
                    // reapareceria so na segunda sessao, que e a pior hora
                    // para reaparecer.
                    'apresentacao': m.apresentacao,
                  },
              ],
            },
            // Gravado SEMPRE, inclusive quando sao todas as marcas. Omitir
            // quando e "todas" pareceria economia, e nao e: a classe pode
            // ganhar uma marca nova entre duas sessoes, e ai "todas" de ontem
            // passaria a incluir uma marca que o usuario nunca viu.
            'gtinsAceitos': [for (final g in gtinsAceitos) '$g'],
          },
      };

  static ListaDeCompras doJson(Map<String, Object?> json) {
    final itens = json['itens'];
    if (itens is! List) return const ListaDeCompras.vazia();

    var lista = const ListaDeCompras.vazia();
    for (final bruto in itens) {
      if (bruto is! Map<String, Object?>) continue;
      final quantidade = bruto['quantidade'];
      if (quantidade is! int || quantidade <= 0) continue;
      try {
        final chave = _leChave(bruto);
        if (chave == null) continue;
        lista = lista.adicionarChave(chave, quantidade: quantidade);
      } on FormatException {
        // Um item ilegivel derruba so ele. Deixar a excecao subir faria a
        // pessoa perder a lista inteira por causa de uma linha.
        continue;
      }
    }
    return lista;
  }

  static ChaveDaLista? _leChave(Map<String, Object?> bruto) {
    final produto = bruto['produto'];
    if (produto is Map<String, Object?>) {
      return ItemPorSku(ProdutoDto.doJson(produto));
    }
    final classe = bruto['classe'];
    if (classe is! Map<String, Object?>) return null;

    final slug = classe['slug'];
    final rotulo = classe['rotulo'];
    if (slug is! String || slug.isEmpty || rotulo is! String) return null;

    final membros = <MarcaDaClasse>[];
    final brutos = classe['membros'];
    if (brutos is List) {
      for (final m in brutos) {
        if (m is! Map<String, Object?>) continue;
        final gtin = int.tryParse('${m['gtin']}');
        if (gtin == null || gtin <= 0) continue;
        final apresentacao = m['apresentacao'];
        membros.add(
          MarcaDaClasse(
            gtin: gtin,
            marca: m['marca'] as String?,
            // Lista gravada antes desta versao nao tem o campo: ausente e
            // "nada a acrescentar", igual a vazio.
            apresentacao: apresentacao is String && apresentacao.isNotEmpty
                ? apresentacao
                : null,
          ),
        );
      }
    }
    // Classe gravada sem membro legivel nao volta. Ela nao poderia entrar na
    // lista de novo (o dominio recusa conjunto aceito vazio) e o servidor
    // responderia 400: descartar a linha e melhor que restaurar um item que
    // so pode dar erro na proxima consulta.
    if (membros.isEmpty) return null;

    // So no nivel do item. Antes isto aceitava o campo dentro de `classe`
    // tambem, "por tolerancia" — e nada nunca gravou ali. Flexibilidade que
    // ninguem exercita nao e robustez: e um segundo formato valido que o
    // proximo leitor tem de descobrir, e foi o que fez um teste meu procurar
    // no lugar errado e ainda assim ver a ida e volta funcionar.
    final aceitosBrutos = bruto['gtinsAceitos'];
    final aceitos = <int>{};
    if (aceitosBrutos is List) {
      for (final g in aceitosBrutos) {
        final gtin = int.tryParse('$g');
        if (gtin != null) aceitos.add(gtin);
      }
    }

    // A INTERSECAO E FEITA AQUI, e nao deixada para o construtor, por uma
    // razao que o construtor nao pode resolver: `ItemPorClasse` trata conjunto
    // vazio como "todas as marcas", mas um conjunto NAO vazio cujos GTINs
    // sumiram todos da classe cai no `assert` dele — e AssertionError nao e
    // FormatException, logo escaparia do `catch` do chamador e levaria A LISTA
    // INTEIRA, nao so este item.
    //
    // Nao e hipotetico: acontece quando a classe muda sob um registro antigo,
    // que e exatamente o que a curadoria de 10/11 fez com cinco GTINs.
    //
    // Cair em "todas" e nao descartar o item: a pessoa escolheu a CLASSE, e a
    // restricao de marca e que ficou sem sentido. Tirar o item da lista por
    // causa disso perderia mais do que alargar a escolha.
    aceitos.retainWhere({for (final m in membros) m.gtin}.contains);

    return ItemPorClasse(
      ClasseDeProduto(
        slug: slug,
        rotulo: rotulo,
        unidadeMedida: classe['unidadeMedida'] as String?,
        quantidadeEmbalagem:
            (classe['quantidadeEmbalagem'] as num?)?.toDouble(),
        membros: membros,
      ),
      aceitos: aceitos,
    );
  }
}
