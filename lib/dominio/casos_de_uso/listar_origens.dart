import '../../core/resultado.dart';
import '../entidades/origem_sugerida.dart';
import '../repositorios/repositorio_de_origens.dart';

/// Lista os pontos de partida oferecidos, do bairro com mais mercados ao com
/// menos.
///
/// A ordenacao vem do servidor e e respeitada aqui: quem tem a contagem e o
/// banco, e reordenar no cliente abriria espaco para as duas ordens
/// divergirem. O caso de uso existe mesmo sendo fino, para que a apresentacao
/// continue dependendo de casos de uso e nao de repositorios — se amanha
/// entrar cache ou filtro, entra aqui e nenhuma tela muda.
class ListarOrigens {
  const ListarOrigens(this._repositorio);

  final RepositorioDeOrigens _repositorio;

  Future<Resultado<List<OrigemSugerida>>> call() => _repositorio.listar();
}
