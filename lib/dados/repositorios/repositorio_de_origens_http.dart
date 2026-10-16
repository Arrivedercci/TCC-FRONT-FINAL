import '../../core/cliente_http.dart';
import '../../core/resultado.dart';
import '../../dominio/entidades/origem_sugerida.dart';
import '../../dominio/repositorios/repositorio_de_origens.dart';
import '../dto/origem_dto.dart';
import 'traducao_de_erro.dart';

class RepositorioDeOrigensHttp implements RepositorioDeOrigens {
  const RepositorioDeOrigensHttp(this._http);

  final ClienteHttp _http;

  @override
  Future<Resultado<List<OrigemSugerida>>> listar() => chamarApi(
        () => _http.obter('/api/origens'),
        (corpo) => [
          for (final item in corpo! as List)
            OrigemDto.doJson(item as Map<String, Object?>),
        ],
      );
}
