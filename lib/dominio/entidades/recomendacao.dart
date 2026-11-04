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

/// Uma linha da cesta: de onde veio o total.
///
/// Tres estados, e a diferenca entre eles muda o que a tela diz:
///
/// - **vendido aqui** — preco presente, `imputado` falso;
/// - **imputado** — o mercado nao vende; entrou pela mediana regional
///   (ADR-007). Conta no custo e desconta na completude;
/// - **sem referencia** — nao ha preco em lugar nenhum da base. Fica fora do
///   custo E da completude, e por isso precisa ser dito: senao o item some da
///   cesta sem explicacao.
class ItemDaCesta {
  const ItemDaCesta({
    required this.gtin,
    required this.quantidade,
    required this.imputado,
    required this.semReferencia,
    this.precoUnitario,
    this.subtotal,
  });

  final int gtin;
  final int quantidade;

  /// Nulo quando nao ha preco. Ja arredondado a dois decimais pelo servidor,
  /// de modo que `precoUnitario * quantidade == subtotal` vale exatamente.
  final double? precoUnitario;

  final double? subtotal;

  final bool imputado;
  final bool semReferencia;

  bool get vendidoAqui => !imputado && !semReferencia;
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

  /// GTINs que faltam. O nome de cada um esta na lista do usuario.
  final List<int> itensFaltantes;

  /// O criterio que mais pesou CONTRA este mercado: o que mais tirou nota.
  /// Nao e o ponto forte dele.
  final Criterio criterioQueMaisPesou;

  /// Quanto cada criterio somou ao custo. Sao penalidades: menor e melhor, e
  /// cada uma vai de zero ate o peso do criterio.
  final Map<Criterio, double> contribuicoes;

  bool get cestaCompleta => itensFaltantes.isEmpty;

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
