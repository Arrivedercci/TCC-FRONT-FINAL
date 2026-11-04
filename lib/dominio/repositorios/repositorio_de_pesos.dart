import '../../core/resultado.dart';
import '../entidades/comparacoes_bwm.dart';
import '../entidades/pesos_elicitados.dart';

/// Resolve o BWM: respostas entram, pesos saem.
///
/// Não existe `salvar` aqui, e a razão mudou em 03/11. Ela era "as respostas
/// não são persistidas em lugar nenhum enquanto consentimento e parecer de CEP
/// não estiverem resolvidos" — o painel de respondentes foi descartado e isso
/// deixou de se aplicar. Hoje as respostas SÃO guardadas, no aparelho, e quem
/// as guarda é `DepositoDePrioridades`.
///
/// Este contrato continua sem `salvar` por separação de papéis: ele fala com o
/// servidor, que calcula e não guarda nada. Juntar as duas coisas num
/// repositório faria parecer que o servidor persiste o que ele não persiste.
abstract interface class RepositorioDePesos {
  Future<Resultado<PesosElicitados>> elicitar(ComparacoesBwm comparacoes);
}
