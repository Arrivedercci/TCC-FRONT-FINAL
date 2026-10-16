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
/// A metodologia passou a ter tres camadas: o vetor do autor (elicitado por
/// BWM, em ElicitacaoDeReferencia), um painel formado pelo uso do app, e um
/// questionario aplicado a parte. Na segunda camada cada respondente tem o
/// proprio vetor, e o ranking dele e calculado com esse vetor — logo o cliente
/// precisa poder enviar pesos.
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
