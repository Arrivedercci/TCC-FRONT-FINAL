/// Os tres criterios do modelo multicriterio.
enum Criterio {
  preco('Preço'),
  distancia('Distância'),
  completude('Completude');

  const Criterio(this.rotulo);

  final String rotulo;
}

/// Os pesos que o servidor usou na resposta — e, desde a elicitacao por BWM,
/// tambem os que o app pode ENVIAR no pedido.
///
/// O comentario anterior aqui dizia que o app nao escolhe pesos, so recebe e
/// mostra. Isso valia enquanto havia um unico vetor; desde a tela de
/// prioridades cada usuario que elicita tem o proprio. (A versao de 15/10
/// atribuia isso a "camada 2 da metodologia" — um painel de respondentes,
/// descartado em 03/11. O que o app faz nao mudou; a justificativa era outra.)
///
/// O que o app continua nao fazendo e inventar pesos: os que ele envia vem
/// sempre de /api/pesos/bwm, e a resposta devolve os que o servidor de fato
/// usou.
class Pesos {
  const Pesos({
    required this.preco,
    required this.distancia,
    required this.completude,
  });

  final double preco;
  final double distancia;
  final double completude;

  double de(Criterio criterio) => switch (criterio) {
        Criterio.preco => preco,
        Criterio.distancia => distancia,
        Criterio.completude => completude,
      };
}

/// Por que a resposta veio como veio. Cada valor pede uma tela diferente, e e
/// por isso que ele e um enum e nao uma lista vazia: lista vazia nao diz se
/// faltou mercado perto ou se todos foram cortados pelo piso.
enum SituacaoDaRecomendacao {
  ok,
  semMercadosNoRaio,
  nenhumAtingeCompletudeMinima,
}

/// De onde veio o preco desta linha da cesta.
///
/// Tres estados, nao duas flags. O app guardava `imputado` e `semReferencia`
/// soltos, o que permite a combinacao `imputado && semReferencia`, que nao
/// existe — e e o mesmo erro que a especificacao da ADR-013 4.1 cometeu no
/// backend, onde o enum proposto tinha dois valores e o terceiro mudava a
/// completude medida. Um enum fecha a porta na compilacao.
enum OrigemDoItem {
  /// O mercado vende; `marcaEscolhida` diz qual marca foi contada.
  local,

  /// Nenhuma marca aceita existe aqui; entrou pela mediana regional (ADR-007).
  /// Conta no custo e desconta na completude.
  imputado,

  /// Nao ha preco nem aqui nem na mediana. Fica fora do custo E do denominador
  /// da completude, para nao punir o mercado por uma lacuna da base — e por
  /// isso precisa ser dito, senao o item some da cesta sem explicacao.
  semReferencia,
}

/// Uma linha da cesta: de onde veio o total.
class ItemDaCesta {
  const ItemDaCesta({
    required this.quantidade,
    required this.origem,
    this.gtin,
    this.chaveId,
    this.rotulo,
    this.marcaEscolhida,
    this.precoUnitario,
    this.subtotal,
  });

  /// O GTIN desta linha. Em modo SKU e sempre o pedido, inclusive quando
  /// imputado. Em modo classe e a marca que venceu NESTE mercado, e vem NULO
  /// quando o item foi imputado: nao houve escolha, e preencher diria que o
  /// mercado vende algo que ele nao vende.
  final int? gtin;

  /// A identidade do item no pedido: GTIN em texto, ou slug da classe. Nula em
  /// resposta de servidor anterior a V2, e e por isso que a tela cai no `gtin`.
  final String? chaveId;

  /// "Leite UHT integral 1 L". Vem do servidor desde a V2 — antes a tela tinha
  /// de buscar na lista do usuario, o que falhava para item removido depois da
  /// consulta.
  final String? rotulo;

  /// A marca contada NESTE mercado. Nula quando imputado, e nula no modo SKU
  /// de servidor antigo. Mostra-la nao e opcional (ADR-013 4.2): o mesmo item
  /// pode ser Betania num mercado e Itambe no outro, e somar isso sem dizer
  /// qual marca entrou esconde do usuario uma substituicao que ele talvez nao
  /// aceite.
  final String? marcaEscolhida;

  final int quantidade;

  /// Nulo quando nao ha preco. Ja arredondado a dois decimais pelo servidor,
  /// de modo que `precoUnitario * quantidade == subtotal` vale exatamente.
  final double? precoUnitario;

  final double? subtotal;

  final OrigemDoItem origem;

  bool get vendidoAqui => origem == OrigemDoItem.local;

  bool get imputado => origem == OrigemDoItem.imputado;

  bool get semReferencia => origem == OrigemDoItem.semReferencia;

  /// O id para olhar na lista do usuario, quando o servidor nao mandou rotulo.
  String get idParaLista => chaveId ?? '${gtin ?? ''}';

  /// O que a tela mostra quando nem o servidor mandou rotulo nem a lista do
  /// usuario tem o item — caso de produto removido depois da consulta.
  ///
  /// Nao monta "GTIN null": em modo classe com item imputado o gtin E nulo de
  /// direito, e ali o slug e a unica identificacao honesta que existe.
  String get rotuloOuId {
    if (rotulo != null && rotulo!.isNotEmpty) return rotulo!;
    if (gtin != null) return 'GTIN $gtin';
    return idParaLista;
  }
}

class MercadoRecomendado {
  const MercadoRecomendado({
    required this.cnpj,
    required this.nome,
    required this.itens,
    this.bairro,
    required this.nota,
    required this.custoCestaEstimado,
    required this.distanciaKm,
    required this.completude,
    required this.itensFaltantes,
    this.itensFaltantesIds = const [],
    required this.criterioQueMaisPesou,
    required this.contribuicoes,
  });

  final String cnpj;
  final String nome;

  /// Como esta gravado no estabelecimento. Nulo quando a fonte nao informou.
  final String? bairro;

  /// A conta item a item. Vazia quando o servidor ainda nao a devolve — a tela
  /// cai no resumo antigo em vez de mostrar uma tabela vazia.
  final List<ItemDaCesta> itens;

  /// Nota de exibicao, de 0 a 100, arredondada a uma casa pelo servidor.
  ///
  /// Internamente o modelo trabalha com `score`, que e CUSTO: menor e melhor
  /// (ADR-007). A nota e a forma de beneficio, `(1 - score) * 100`. Guardar a
  /// nota, e nao o score, mantem a tela livre de inverter sinal.
  final double nota;

  /// Ja somado pelo servidor com BigDecimal. O app nunca faz conta com isto.
  final double custoCestaEstimado;

  final double distanciaKm;

  /// Fracao da lista que o mercado cobre, entre 0 e 1.
  final double completude;

  /// GTINs que faltam. CAMPO LEGADO: so entra item cuja chave e um SKU,
  /// porque classe nao tem GTIN. Mantido com o tipo que sempre teve — o app
  /// faz `(gtin as num).toInt()` em cada elemento, e trocar por texto o
  /// derrubaria em toda consulta.
  final List<int> itensFaltantes;

  /// TODOS os faltantes, por chaveId: GTIN em texto, ou slug da classe. Vazia
  /// em resposta de servidor anterior a V2.
  final List<String> itensFaltantesIds;

  /// O criterio que mais pesou CONTRA este mercado: o que mais tirou nota.
  /// Nao e o ponto forte dele.
  final Criterio criterioQueMaisPesou;

  /// Quanto cada criterio somou ao custo. Sao penalidades: menor e melhor, e
  /// cada uma vai de zero ate o peso do criterio.
  final Map<Criterio, double> contribuicoes;

  /// Os DOIS precisam estar vazios. `itensFaltantes` cobre servidor antigo e
  /// modo SKU; `itensFaltantesIds` cobre classe, que nao aparece no primeiro.
  /// Olhar so um deles marcaria como completa uma cesta a que falta uma classe.
  bool get cestaCompleta =>
      itensFaltantes.isEmpty && itensFaltantesIds.isEmpty;

  /// A nota na escala 0..1, que e a que as barras desenham.
  double get notaNormalizada => (nota / 100).clamp(0.0, 1.0);
}

class Recomendacao {
  const Recomendacao({
    required this.situacao,
    required this.estrategia,
    required this.pesos,
    required this.candidatosEncontrados,
    required this.eliminadosPeloPiso,
    required this.mercados,
  });

  final SituacaoDaRecomendacao situacao;

  /// Nome da estrategia de agregacao usada (SAW, por enquanto). Vai para a
  /// tela porque a monografia compara estrategias: sem isso, ninguem sabe
  /// qual delas produziu o ranking que esta vendo.
  final String estrategia;

  final Pesos pesos;
  final int candidatosEncontrados;
  final int eliminadosPeloPiso;
  final List<MercadoRecomendado> mercados;

  bool get temMercados => mercados.isNotEmpty;

  int get quantidadeCompleta =>
      mercados.where((mercado) => mercado.cestaCompleta).length;

  /// Ha resultado, mas nenhum mercado tem a lista inteira. Nao e erro: e o
  /// estado normal de uma cesta com um item raro, e merece tela propria.
  bool get nenhumMercadoCompleto => temMercados && quantidadeCompleta == 0;
}
