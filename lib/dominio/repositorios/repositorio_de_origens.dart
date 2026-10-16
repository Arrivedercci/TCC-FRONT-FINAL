import '../../core/resultado.dart';
import '../entidades/origem_sugerida.dart';

/// De onde vem a lista de pontos de partida oferecidos.
///
/// Como em `ServicoDeLocalizacao`, nao existe `salvar`: a origem escolhida nao
/// e persistida em lugar nenhum (ADR-008). Este contrato so le.
abstract interface class RepositorioDeOrigens {
  Future<Resultado<List<OrigemSugerida>>> listar();
}
