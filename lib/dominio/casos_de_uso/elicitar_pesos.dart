import '../../core/resultado.dart';
import '../entidades/comparacoes_bwm.dart';
import '../entidades/pesos_elicitados.dart';
import '../repositorios/repositorio_de_pesos.dart';

/// Converte as respostas do BWM em pesos.
///
/// O cálculo fica no servidor de propósito. Resolvê-lo aqui pouparia uma ida à
/// rede, mas seriam duas implementações do mesmo programa linear livres para
/// divergir, e só a do servidor está conferida contra referência independente.
class ElicitarPesos {
  const ElicitarPesos(this._repositorio);

  final RepositorioDePesos _repositorio;

  Future<Resultado<PesosElicitados>> call(ComparacoesBwm comparacoes) =>
      _repositorio.elicitar(comparacoes);
}
