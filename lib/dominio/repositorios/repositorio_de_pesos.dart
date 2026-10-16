import '../../core/resultado.dart';
import '../entidades/comparacoes_bwm.dart';
import '../entidades/pesos_elicitados.dart';

/// Resolve o BWM. Como nos outros contratos, não existe `salvar`: as respostas
/// não são persistidas em lugar nenhum enquanto consentimento e parecer de CEP
/// não estiverem resolvidos.
abstract interface class RepositorioDePesos {
  Future<Resultado<PesosElicitados>> elicitar(ComparacoesBwm comparacoes);
}
