import '../../core/erros.dart';
import '../../core/resultado.dart';
import '../entidades/pedido_de_recomendacao.dart';
import '../entidades/recomendacao.dart';
import '../repositorios/repositorio_de_recomendacoes.dart';

/// Pede o ranking de mercados para uma lista.
class RecomendarMercados {
  const RecomendarMercados(this._repositorio);

  /// Espelha o `@Size(max = 100)` do RecomendacaoRequest.
  static const int maximoDeItens = 100;

  final RepositorioDeRecomendacoes _repositorio;

  Future<Resultado<Recomendacao>> call(PedidoDeRecomendacao pedido) {
    if (pedido.lista.estaVazia) {
      return Future.value(
        const Falha(EntradaInvalida('Sua lista está vazia.')),
      );
    }
    if (pedido.lista.quantidadeDeProdutos > maximoDeItens) {
      return Future.value(
        const Falha(EntradaInvalida('A lista passa de 100 produtos.')),
      );
    }
    if (pedido.raioKm <= 0) {
      return Future.value(
        const Falha(EntradaInvalida('O raio de busca tem de ser positivo.')),
      );
    }
    return _repositorio.recomendar(pedido);
  }
}
