import '../../core/cliente_http.dart';
import '../../core/resultado.dart';
import '../../dominio/entidades/produto.dart';
import '../../dominio/repositorios/repositorio_de_produtos.dart';
import '../dto/produto_dto.dart';
import 'traducao_de_erro.dart';

class RepositorioDeProdutosHttp implements RepositorioDeProdutos {
  const RepositorioDeProdutosHttp(this._http);

  final ClienteHttp _http;

  @override
  Future<Resultado<List<Produto>>> buscarPorTermo(String termo) => chamarApi(
        () => _http.obter('/api/produtos', parametros: {'termo': termo}),
        (corpo) => [
          for (final item in corpo! as List)
            ProdutoDto.doJson(item as Map<String, Object?>),
        ],
      );
}
