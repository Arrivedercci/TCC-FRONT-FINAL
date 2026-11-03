import '../../dominio/entidades/produto.dart';

/// Traducao entre o JSON da API e a entidade do dominio.
///
/// Fica aqui, e nao na entidade, para que `Produto` nao saiba que existe
/// JSON. Se o formato do servidor mudar, muda este arquivo.
abstract final class ProdutoDto {
  /// O caminho de volta, para a lista guardada no aparelho.
  ///
  /// Usa o MESMO formato que a API manda, inclusive o gtin como String, para
  /// que `doJson` leia os dois sem saber de onde vieram. Um formato proprio de
  /// armazenamento divergiria do da rede na primeira vez que um campo entrasse.
  static Map<String, Object?> paraJson(Produto produto) => {
        'gtin': '${produto.gtin}',
        'descricao': produto.descricao,
        'marca': produto.marca,
        'unidadeMedida': produto.unidadeMedida,
        'quantidadeEmbalagem': produto.quantidadeEmbalagem,
        'categoria': produto.categoria,
      };

  static Produto doJson(Map<String, Object?> json) {
    // O servidor manda o gtin como String de proposito: um numero acima de
    // 2^53 perderia precisao no JSON.parse de um cliente JavaScript.
    final gtin = int.tryParse('${json['gtin']}');
    if (gtin == null) {
      throw const FormatException('gtin ausente ou nao numerico');
    }
    final descricao = json['descricao'];
    if (descricao is! String) {
      throw const FormatException('descricao ausente');
    }
    return Produto(
      gtin: gtin,
      descricao: descricao,
      marca: json['marca'] as String?,
      unidadeMedida: json['unidadeMedida'] as String?,
      quantidadeEmbalagem: (json['quantidadeEmbalagem'] as num?)?.toDouble(),
      categoria: json['categoria'] as String?,
    );
  }
}
