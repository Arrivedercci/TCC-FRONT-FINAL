import 'texto_de_classe.dart';

/// Uma marca que a classe aceita: o que o usuario ve e pode desmarcar.
class MarcaDaClasse {
  const MarcaDaClasse({required this.gtin, this.marca, this.apresentacao});

  final int gtin;

  /// Nula quando a nota nao declarou marca. A tela cai no GTIN, que e feio e
  /// honesto; inventar "Sem marca" afirmaria algo que o dado nao diz.
  final String? marca;

  /// A transcricao curada do GTIN: "integral 1 L com tampa", "IQF zip 1 kg".
  ///
  /// Nao e para mostrar sempre. Embaixo de toda marca ela repetiria o rotulo da
  /// classe sem distinguir nada; ela serve para desempatar DUAS MARCAS DE MESMO
  /// NOME, e quem sabe se ha empate e a classe, nao o membro. Ver
  /// `ClasseDeProduto.distincaoDe`.
  ///
  /// Nula em base carregada antes da migracao V3 do servidor, e nula tambem no
  /// produto avulso, que nao passou pela curadoria de classe.
  final String? apresentacao;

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

  /// O que distingue este membro dos outros de MESMO NOME, ou nulo quando o
  /// nome dele ja e unico na classe.
  ///
  /// Acontece de verdade: a Betania tem dois codigos de leite UHT integral 1 L
  /// ("com tampa" e sem), a Finna tres de farinha de trigo (papel, plastico e
  /// vitaminada), e Sadia e Seara dois cada de coxa (IQF e bandeja). Sem isto a
  /// folha mostra duas linhas "Betania" iguais, e desmarcar uma delas e escolher
  /// no escuro.
  ///
  /// Nulo quando nao ha empate, de proposito: a apresentacao embaixo de TODAS as
  /// marcas repetiria o rotulo da classe ("integral 1 L" sob "Leite UHT integral
  /// 1 L") e gastaria uma linha para nao dizer nada.
  ///
  /// Nao da para distinguir por tamanho de embalagem: o invariante da ADR-013
  /// 2.3 obriga todos os membros a terem a MESMA unidade e a mesma quantidade da
  /// classe. A apresentacao curada e a unica coisa que sobra.
  String? distincaoDe(int gtin) {
    final membro = membroDe(gtin);
    if (membro == null) return null;
    final texto = membro.apresentacao;
    if (texto == null || texto.isEmpty) return null;
    return _nomesRepetidos.contains(membro.rotulo) ? texto : null;
  }

  /// O nome como a tela mostra: com a distincao atras quando ela e necessaria.
  String rotuloVisivelDe(MarcaDaClasse membro) {
    final distincao = distincaoDe(membro.gtin);
    return distincao == null ? membro.rotulo : '${membro.rotulo} · $distincao';
  }

  MarcaDaClasse? membroDe(int gtin) {
    for (final m in membros) {
      if (m.gtin == gtin) return m;
    }
    return null;
  }

  /// Os rotulos que aparecem mais de uma vez.
  ///
  /// Compara o ROTULO exato, o texto que a tela mostra, e nao uma forma
  /// normalizada da marca. Nao e descuido: o problema e duas linhas com o MESMO
  /// TEXTO, que ninguem consegue separar olhando. Se duas marcas saem escritas
  /// diferente — uma com acento, outra sem —, a pessoa ja as distingue sem
  /// ajuda, e acrescentar a apresentacao nas duas so gastaria linha.
  ///
  /// (No servidor a comparacao e sem acento e sem caixa, porque la a pergunta e
  /// outra: se a curadoria transcreveu a mesma coisa duas vezes.)
  Set<String> get _nomesRepetidos {
    final vistos = <String>{};
    final repetidos = <String>{};
    for (final m in membros) {
      if (!vistos.add(m.rotulo)) repetidos.add(m.rotulo);
    }
    return repetidos;
  }

  /// "5 marcas" — o sufixo que a linha da lista mostra.
  String get resumoDeMarcas =>
      membros.length == 1 ? '1 marca' : '${membros.length} marcas';

  /// "Betânia, Itambé e mais 3" — para a linha, quando ha espaco.
  String descricaoDasMarcas(Set<int> aceitos) {
    final nomes = [
      for (final m in membros)
        if (aceitos.contains(m.gtin)) rotuloVisivelDe(m),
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
