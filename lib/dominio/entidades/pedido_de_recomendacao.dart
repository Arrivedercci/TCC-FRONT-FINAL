import 'lista_de_compras.dart';
import 'localizacao.dart';
import 'recomendacao.dart' show Pesos;

/// O que o dominio precisa para pedir uma recomendacao.
///
/// ESTE CAMPO `pesos` MUDOU DE DECISAO. Antes ele nao existia, e o comentario
/// aqui dizia que o app omitia pesos de proposito, porque eles eram "decisao
/// metodologica do servidor" e deixar o cliente escolher "esvaziaria o criterio
/// que o trabalho defende". Isso valia enquanto havia um unico vetor de pesos.
///
/// O desenho de 15/10 previa tres camadas de metodologia, e a segunda era um
/// painel formado pelo uso do app. ESSE PAINEL FOI DESCARTADO em 03/11: o
/// padrao do sistema e a elicitacao de referencia do autor (um respondente,
/// em ElicitacaoDeReferencia) e o BWM no app e personalizacao, nao coleta.
///
/// O cliente continua precisando enviar pesos, pela razao que sobrou: cada
/// usuario que elicita tem o proprio vetor, e o ranking dele e calculado com
/// esse vetor. Desde 03/11 o vetor tambem sobrevive entre sessoes, guardado no
/// aparelho (DepositoDePrioridades).
///
/// O que mantem o criterio nao e mais a impossibilidade de enviar: e a
/// procedencia. Nulo usa os pesos do servidor; quando preenchido, o app so
/// coloca aqui um vetor que veio de /api/pesos/bwm, nunca um montado a mao. E
/// a resposta da recomendacao devolve os pesos que o servidor usou, entao o
/// que produziu o ranking fica visivel na tela.
class PedidoDeRecomendacao {
  const PedidoDeRecomendacao({
    required this.lista,
    required this.origem,
    required this.raioKm,
    this.municipioIbge,
    this.pesos,
  });

  final ListaDeCompras lista;
  final Coordenada origem;
  final double raioKm;
  final int? municipioIbge;

  /// Nulo usa os pesos do servidor.
  final Pesos? pesos;
}
