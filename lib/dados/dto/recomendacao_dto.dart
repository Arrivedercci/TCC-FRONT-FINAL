import '../../dominio/entidades/chave_da_lista.dart';
import '../../dominio/entidades/lista_de_compras.dart';
import '../../dominio/entidades/pedido_de_recomendacao.dart';
import '../../dominio/entidades/recomendacao.dart';

abstract final class PedidoDto {
  /// Monta o corpo de POST /api/recomendacoes.
  ///
  /// ESTE COMENTARIO ESTAVA ERRADO desde 15/10. Ele dizia que o campo `pesos`
  /// era "omitido de proposito" e que mandar pesos do cliente "transformaria a
  /// escolha metodologica num ajuste de interface" — e tres linhas abaixo o
  /// codigo manda pesos. A frase valia enquanto havia um unico vetor; desde a
  /// tela de prioridades, o que mantem o criterio nao e a omissao, e a
  /// PROCEDENCIA: o vetor enviado saiu sempre de /api/pesos/bwm, a partir de
  /// respostas declaradas, e a resposta devolve os pesos que o servidor de
  /// fato usou.
  ///
  /// O campo continua sendo omitido QUANDO NULO, e ai o servidor usa os pesos
  /// dele (a elicitacao de referencia do autor).
  static Map<String, Object?> paraJson(PedidoDeRecomendacao pedido) => {
        'itens': [
          for (final item in pedido.lista.itens) _item(item),
        ],
        'latitude': pedido.origem.latitude,
        'longitude': pedido.origem.longitude,
        'raioKm': pedido.raioKm,
        if (pedido.municipioIbge != null) 'municipioIbge': pedido.municipioIbge,
        // Omitido quando nulo, nao enviado como null: o servidor distingue
        // "nao informado" (usa os pesos dele) de um vetor informado, e um null
        // explicito no corpo pediria ao desserializador para decidir qual dos
        // dois e.
        if (pedido.pesos != null)
          'pesos': {
            'preco': pedido.pesos!.preco,
            'distancia': pedido.pesos!.distancia,
            'completude': pedido.pesos!.completude,
          },
      };

  /// Uma das tres formas do item (ADR-013 5).
  ///
  /// O modo SKU sai BYTE A BYTE como saia antes da V2 — `{gtin, quantidade}` —
  /// e isso nao e nostalgia: e a prova de que a mudanca e aditiva. O servidor
  /// recebe de um app novo com lista de SKUs exatamente o que recebia do
  /// antigo, logo o experimento da ADR-013 continua comparavel.
  ///
  /// `gtinsAceitos` so vai quando o usuario RESTRINGIU. Classe inteira manda
  /// so o slug e deixa o servidor expandir, porque a classe pode ter ganhado
  /// uma marca desde a ultima vez que o app a leu, e mandar a lista velha
  /// congelaria o conjunto aceito numa foto antiga sem ninguem pedir.
  static Map<String, Object?> _item(ItemDaLista item) =>
      switch (item.chave) {
        ItemPorSku(:final produto) => {
            'gtin': produto.gtin,
            'quantidade': item.quantidade,
          },
        // Variavel TIPADA no padrao, e nao campos destruturados: `aceitaTodas`
        // existe em ItemPorClasse e nao em ChaveDaLista, e dentro do switch a
        // variavel original continua com o tipo da base.
        final ItemPorClasse chave => {
            'classe': chave.classe.slug,
            if (!chave.aceitaTodas)
              'gtinsAceitos': chave.gtinsAceitos.toList()..sort(),
            'quantidade': item.quantidade,
          },
      };
}

abstract final class RecomendacaoDto {
  static Recomendacao doJson(Map<String, Object?> json) {
    final mercados = json['mercados'];
    if (mercados is! List) {
      throw const FormatException('lista de mercados ausente');
    }
    return Recomendacao(
      situacao: _situacao(json['situacao']),
      estrategia: json['estrategia'] as String? ?? 'desconhecida',
      pesos: _pesos(json['pesos']),
      candidatosEncontrados: (json['candidatosEncontrados'] as num?)?.toInt() ?? 0,
      eliminadosPeloPiso: (json['eliminadosPeloPiso'] as num?)?.toInt() ?? 0,
      mercados: [
        for (final mercado in mercados)
          _mercado(mercado as Map<String, Object?>),
      ],
    );
  }

  /// Um valor de situacao desconhecido nao pode virar `ok` por descuido: seria
  /// mostrar um ranking vazio como se fosse resposta boa. Ele vira
  /// FormatException e a tela avisa que app e API divergiram.
  static SituacaoDaRecomendacao _situacao(Object? bruto) => switch (bruto) {
        'OK' => SituacaoDaRecomendacao.ok,
        'SEM_MERCADOS_NO_RAIO' => SituacaoDaRecomendacao.semMercadosNoRaio,
        'NENHUM_ATINGE_COMPLETUDE_MINIMA' =>
          SituacaoDaRecomendacao.nenhumAtingeCompletudeMinima,
        _ => throw FormatException('situacao desconhecida: $bruto'),
      };

  static Pesos _pesos(Object? bruto) {
    final mapa = bruto is Map<String, Object?> ? bruto : const <String, Object?>{};
    double peso(String chave) => (mapa[chave] as num?)?.toDouble() ?? 0;
    return Pesos(
      preco: peso('preco'),
      distancia: peso('distancia'),
      completude: peso('completude'),
    );
  }

  static Criterio _criterio(Object? bruto) => switch (bruto) {
        'PRECO' => Criterio.preco,
        'DISTANCIA' => Criterio.distancia,
        'COMPLETUDE' => Criterio.completude,
        _ => throw FormatException('criterio desconhecido: $bruto'),
      };

  static ItemDaCesta _item(Map<String, Object?> json) => ItemDaCesta(
        // Nulo e um valor legitimo aqui: em modo classe, item imputado nao tem
        // marca vencedora. Era `?? 0`, e zero afirmaria um GTIN que nao existe.
        gtin: (json['gtin'] as num?)?.toInt(),
        chaveId: json['chaveId'] as String?,
        rotulo: json['rotulo'] as String?,
        marcaEscolhida: json['marcaEscolhida'] as String?,
        quantidade: (json['quantidade'] as num?)?.toInt() ?? 1,
        precoUnitario: (json['precoUnitario'] as num?)?.toDouble(),
        subtotal: (json['subtotal'] as num?)?.toDouble(),
        origem: _origem(json),
      );

  /// `origem` e a fonte da verdade; as duas flags sao o caminho de volta para
  /// resposta de servidor anterior a V2.
  ///
  /// Quando as duas flags vem verdadeiras — combinacao que o servidor nunca
  /// produz, mas que o formato antigo permitia escrever — vale
  /// `semReferencia`, que e o estado conservador: ele tira o item do custo e do
  /// denominador da completude, em vez de cobrar o usuario por um preco que
  /// talvez nao exista.
  ///
  /// Valor desconhecido FALHA, pelo mesmo motivo de `_situacao`: um estado novo
  /// do servidor virando `local` por descuido diria que o mercado vende algo
  /// que ele nao vende, e isso entra na conta da cesta.
  static OrigemDoItem _origem(Map<String, Object?> json) {
    final bruto = json['origem'];
    if (bruto == null) {
      if (json['semReferencia'] == true) return OrigemDoItem.semReferencia;
      if (json['imputado'] == true) return OrigemDoItem.imputado;
      return OrigemDoItem.local;
    }
    return switch (bruto) {
      'LOCAL' => OrigemDoItem.local,
      'IMPUTADO' => OrigemDoItem.imputado,
      'SEM_REFERENCIA' => OrigemDoItem.semReferencia,
      _ => throw FormatException('origem desconhecida: $bruto'),
    };
  }

  static MercadoRecomendado _mercado(Map<String, Object?> json) {
    final faltantes = json['itensFaltantes'];
    final faltantesIds = json['itensFaltantesIds'];
    final contribuicoes = json['contribuicoes'];
    final itens = json['itens'];
    return MercadoRecomendado(
      cnpj: json['cnpj'] as String? ?? '',
      nome: json['nome'] as String? ?? 'Mercado sem nome',
      bairro: json['bairro'] as String?,
      itens: [
        if (itens is List)
          for (final item in itens) _item(item as Map<String, Object?>),
      ],
      nota: (json['nota'] as num?)?.toDouble() ?? 0,
      custoCestaEstimado: (json['custoCestaEstimado'] as num?)?.toDouble() ?? 0,
      distanciaKm: (json['distanciaKm'] as num?)?.toDouble() ?? 0,
      completude: (json['completude'] as num?)?.toDouble() ?? 0,
      itensFaltantes: [
        if (faltantes is List)
          for (final gtin in faltantes) (gtin as num).toInt(),
      ],
      itensFaltantesIds: [
        if (faltantesIds is List)
          for (final id in faltantesIds) '$id',
      ],
      criterioQueMaisPesou: _criterio(json['criterioQueMaisPesou']),
      contribuicoes: {
        if (contribuicoes is Map<String, Object?>)
          for (final entrada in contribuicoes.entries)
            _criterio(entrada.key): (entrada.value as num).toDouble(),
      },
    );
  }
}
