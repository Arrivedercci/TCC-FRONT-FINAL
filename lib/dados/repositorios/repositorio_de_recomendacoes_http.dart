import '../../core/cliente_http.dart';
import '../../core/resultado.dart';
import '../../dominio/entidades/pedido_de_recomendacao.dart';
import '../../dominio/entidades/recomendacao.dart';
import '../../dominio/repositorios/repositorio_de_recomendacoes.dart';
import '../dto/recomendacao_dto.dart';
import 'traducao_de_erro.dart';

class RepositorioDeRecomendacoesHttp implements RepositorioDeRecomendacoes {
  const RepositorioDeRecomendacoesHttp(this._http);

  final ClienteHttp _http;

  @override
  Future<Resultado<Recomendacao>> recomendar(PedidoDeRecomendacao pedido) =>
      chamarApi(
        () => _http.publicar(
          '/api/recomendacoes',
          corpo: PedidoDto.paraJson(pedido),
        ),
        (corpo) => RecomendacaoDto.doJson(corpo! as Map<String, Object?>),
      );
}
