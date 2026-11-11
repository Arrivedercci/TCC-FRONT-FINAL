import '../../core/cliente_http.dart';
import '../../core/resultado.dart';
import '../../dominio/entidades/classe_de_produto.dart';
import '../../dominio/repositorios/repositorio_de_classes.dart';
import '../dto/classe_dto.dart';
import 'traducao_de_erro.dart';

class RepositorioDeClassesHttp implements RepositorioDeClasses {
  const RepositorioDeClassesHttp(this._http);

  final ClienteHttp _http;

  @override
  Future<Resultado<List<ClasseDeProduto>>> buscarPorTermo(String termo) =>
      chamarApi(
        () => _http.obter('/api/classes', parametros: {'termo': termo}),
        (corpo) => [
          for (final item in corpo! as List)
            ClasseDto.doJson(item as Map<String, Object?>),
        ],
      );
}
