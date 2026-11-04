import 'comparacoes_bwm.dart';
import 'pesos_elicitados.dart';
import 'recomendacao.dart' show Pesos;

/// De quem são os pesos que o ranking está usando.
///
/// Duas possibilidades, e só duas: o padrão do sistema, que é a elicitação de
/// referência do autor (`ElicitacaoDeReferencia`, no servidor), ou um vetor que
/// o próprio usuário elicitou neste aparelho.
///
/// É tipo selado e não um `Pesos?` solto porque as duas situações carregam
/// coisas diferentes: o padrão não tem respostas, nem ξ, nem data, e um vetor
/// personalizado sem as respostas que o geraram seria um vetor sem procedência.
/// Com o selado, quem mostra o estado na tela não compila sem tratar os dois.
sealed class Prioridades {
  const Prioridades();

  /// O vetor a enviar no pedido de recomendação.
  ///
  /// Nulo no padrão, de propósito: `PedidoDeRecomendacao.pesos` nulo é
  /// exatamente "use os seus", e assim o caminho do padrão não precisa de um
  /// vetor de mentirinha que teria de ser mantido igual ao do servidor.
  Pesos? get pesos;
}

final class PrioridadesPadrao extends Prioridades {
  const PrioridadesPadrao();

  @override
  Pesos? get pesos => null;
}

/// O que o usuário elicitou: as respostas, o vetor que o servidor devolveu a
/// partir delas, o ξᴸ e quando foi.
///
/// As respostas ficam guardadas junto com o vetor, e não só o vetor, porque é
/// o que preserva a procedência: um vetor salvo sozinho seria indistinguível de
/// um montado à mão, e a regra do app é que todo vetor enviado tenha saído de
/// `/api/pesos/bwm` a partir de respostas declaradas. São também elas que
/// permitem reabrir a tela com o formulário preenchido.
final class PrioridadesPersonalizadas extends Prioridades {
  const PrioridadesPersonalizadas({
    required this.respostas,
    required this.elicitados,
    required this.elicitadasEm,
  });

  final ComparacoesBwm respostas;

  /// Vetor, ξᴸ e os dois sinais de qualidade, como vieram do servidor.
  final PesosElicitados elicitados;

  final DateTime elicitadasEm;

  @override
  Pesos get pesos => elicitados.pesos;
}
