import 'lista_de_compras.dart';
import 'localizacao.dart';

/// O que o dominio precisa para pedir uma recomendacao.
///
/// Note o que NAO esta aqui: pesos. O corpo da API aceita, mas o app omite de
/// proposito — os pesos sao decisao metodologica do servidor, e deixar o
/// cliente escolher esvaziaria o criterio que o trabalho defende.
class PedidoDeRecomendacao {
  const PedidoDeRecomendacao({
    required this.lista,
    required this.origem,
    required this.raioKm,
    this.municipioIbge,
  });

  final ListaDeCompras lista;
  final Coordenada origem;
  final double raioKm;
  final int? municipioIbge;
}
