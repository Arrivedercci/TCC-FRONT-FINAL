import '../../core/cliente_http.dart';
import '../../core/resultado.dart';
import '../../dominio/entidades/comparacoes_bwm.dart';
import '../../dominio/entidades/pesos_elicitados.dart';
import '../../dominio/repositorios/repositorio_de_pesos.dart';
import '../dto/pesos_bwm_dto.dart';
import 'traducao_de_erro.dart';

class RepositorioDePesosHttp implements RepositorioDePesos {
  const RepositorioDePesosHttp(this._http);

  final ClienteHttp _http;

  @override
  Future<Resultado<PesosElicitados>> elicitar(ComparacoesBwm comparacoes) =>
      chamarApi(
        () => _http.publicar(
          '/api/pesos/bwm',
          corpo: ComparacoesBwmDto.paraJson(comparacoes),
        ),
        (corpo) => PesosElicitadosDto.doJson(corpo! as Map<String, Object?>),
      );
}
