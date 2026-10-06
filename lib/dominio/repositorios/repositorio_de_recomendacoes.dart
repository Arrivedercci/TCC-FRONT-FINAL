import '../../core/resultado.dart';
import '../entidades/pedido_de_recomendacao.dart';
import '../entidades/recomendacao.dart';

abstract interface class RepositorioDeRecomendacoes {
  Future<Resultado<Recomendacao>> recomendar(PedidoDeRecomendacao pedido);
}
