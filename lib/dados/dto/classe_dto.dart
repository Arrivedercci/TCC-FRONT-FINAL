import '../../dominio/entidades/classe_de_produto.dart';

/// Traducao entre o JSON de `/api/classes` e a entidade do dominio.
///
/// O gtin do membro vem como String, igual a `ProdutoDto` e pela mesma razao:
/// o servidor manda texto de proposito, porque um inteiro de 14 digitos perde
/// precisao no `JSON.parse` de um cliente JavaScript.
abstract final class ClasseDto {
  static ClasseDeProduto doJson(Map<String, Object?> json) {
    final slug = json['slug'];
    if (slug is! String || slug.isEmpty) {
      throw const FormatException('slug da classe ausente');
    }
    final rotulo = json['rotulo'];
    if (rotulo is! String || rotulo.isEmpty) {
      throw const FormatException('rotulo da classe ausente');
    }
    final membros = json['membros'];
    return ClasseDeProduto(
      slug: slug,
      rotulo: rotulo,
      unidadeMedida: json['unidadeMedida'] as String?,
      quantidadeEmbalagem: (json['quantidadeEmbalagem'] as num?)?.toDouble(),
      membros: _membros(membros),
    );
  }

  static List<MarcaDaClasse> _membros(Object? brutos) {
    if (brutos is! List) return const [];
    final saida = <MarcaDaClasse>[];
    for (final bruto in brutos) {
      if (bruto is! Map<String, Object?>) continue;
      final membro = _membro(bruto);
      if (membro != null) saida.add(membro);
    }
    return saida;
  }

  /// Membro com gtin ilegivel derruba SO ELE, nao a classe. Uma marca perdida
  /// deixa a classe com uma opcao a menos; uma excecao aqui tiraria a classe
  /// inteira da busca, e o usuario perderia a substituicao por causa de um
  /// campo torto numa marca que ele talvez nem quisesse.
  static MarcaDaClasse? _membro(Map<String, Object?> json) {
    final gtin = int.tryParse('${json['gtin']}');
    if (gtin == null || gtin <= 0) return null;
    final marca = json['marca'];
    final apresentacao = json['apresentacao'];
    return MarcaDaClasse(
      gtin: gtin,
      marca: marca is String ? marca : null,
      // Ausente ate a migracao V3 do servidor, e vazia se a curadoria nao
      // transcreveu: os dois casos sao "nada a acrescentar", nao "texto vazio".
      apresentacao:
          apresentacao is String && apresentacao.isNotEmpty ? apresentacao : null,
    );
  }
}
