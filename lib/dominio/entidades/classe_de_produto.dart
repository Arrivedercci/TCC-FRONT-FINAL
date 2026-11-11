import 'texto_de_classe.dart';

/// Uma marca que a classe aceita: o que o usuario ve e pode desmarcar.
class MarcaDaClasse {
  const MarcaDaClasse({required this.gtin, this.marca});

  final int gtin;

  /// Nula quando a nota nao declarou marca. A tela cai no GTIN, que e feio e
  /// honesto; inventar "Sem marca" afirmaria algo que o dado nao diz.
  final String? marca;

  /// O nome que a tela mostra, em caixa de nome (`core/texto.dart`).
  String get rotulo => marca == null || marca!.isEmpty
      ? 'GTIN $gtin'
      : rotuloDeMarca(marca!);

  @override
  bool operator ==(Object other) => other is MarcaDaClasse && other.gtin == gtin;

  @override
  int get hashCode => gtin.hashCode;
}

/// Um conjunto de GTINs que o consumidor trata como intercambiaveis — mesmo
/// produto, mesma apresentacao, marcas diferentes (ADR-013).
///
/// `membros` e o que o servidor classificou NO BANCO, o que em pratica
/// significa GTIN com observacao: oferecer uma marca sem preco em lugar nenhum
/// seria oferecer uma escolha que nao muda nada. Por isso a lista pode vir
/// vazia, e `temMembros` existe — uma classe sem membro nao pode entrar na
/// lista, porque o dominio recusa conjunto aceito vazio.
class ClasseDeProduto {
  const ClasseDeProduto({
    required this.slug,
    required this.rotulo,
    required this.membros,
    this.unidadeMedida,
    this.quantidadeEmbalagem,
  });

  final String slug;

  /// Ja vem legivel do servidor ("Leite UHT integral 1 L"), ao contrario da
  /// descricao de produto, que vem da nota em CAIXA ALTA. Nao passa por caixa
  /// de nome: ele foi escrito a mao no `classes.csv`.
  final String rotulo;

  final List<MarcaDaClasse> membros;
  final String? unidadeMedida;
  final double? quantidadeEmbalagem;

  bool get temMembros => membros.isNotEmpty;

  Set<int> get todosOsGtins => {for (final m in membros) m.gtin};

  /// "5 marcas" — o sufixo que a linha da lista mostra.
  String get resumoDeMarcas =>
      membros.length == 1 ? '1 marca' : '${membros.length} marcas';

  /// "Betânia, Itambé e mais 3" — para a linha, quando ha espaco.
  String descricaoDasMarcas(Set<int> aceitos) {
    final nomes = [
      for (final m in membros)
        if (aceitos.contains(m.gtin)) m.rotulo,
    ];
    if (nomes.isEmpty) return 'nenhuma marca aceita';
    if (nomes.length <= 2) return nomes.join(' e ');
    return '${nomes.take(2).join(', ')} e mais ${nomes.length - 2}';
  }

  @override
  bool operator ==(Object other) =>
      other is ClasseDeProduto && other.slug == slug;

  @override
  int get hashCode => slug.hashCode;
}
