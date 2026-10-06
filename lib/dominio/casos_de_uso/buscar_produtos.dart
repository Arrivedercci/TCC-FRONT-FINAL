import '../../core/erros.dart';
import '../../core/resultado.dart';
import '../entidades/produto.dart';
import '../repositorios/repositorio_de_produtos.dart';

/// Busca produtos por texto livre.
///
/// A regra dos dois caracteres esta aqui, e nao na tela, porque ela e do
/// problema e nao da interface: com um caractere o trigrama nao tem o que
/// comparar e a consulta devolveria ruido. O servidor aplica a mesma regra —
/// repeti-la no cliente evita uma ida a rede que ja se sabe inutil, sem
/// transferir a responsabilidade.
class BuscarProdutos {
  const BuscarProdutos(this._repositorio);

  static const int tamanhoMinimoDoTermo = 2;

  final RepositorioDeProdutos _repositorio;

  Future<Resultado<List<Produto>>> call(String termo) {
    final limpo = termo.trim();
    if (limpo.length < tamanhoMinimoDoTermo) {
      return Future.value(
        const Falha(EntradaInvalida('Digite ao menos duas letras.')),
      );
    }
    return _repositorio.buscarPorTermo(limpo);
  }
}
