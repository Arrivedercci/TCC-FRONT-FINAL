import 'recomendacao.dart' show Pesos;

/// O que o BWM devolve: os pesos e os dois sinais de qualidade.
class PesosElicitados {
  const PesosElicitados({
    required this.pesos,
    required this.xi,
    required this.ordemPreservada,
    required this.mereceRevisao,
  });

  final Pesos pesos;

  /// O ξ do modelo linear. Zero significa respostas perfeitamente
  /// consistentes; quanto maior, mais o respondente se contradisse.
  ///
  /// Não se divide pelo índice de consistência tabelado: essa razão pertence ao
  /// modelo não linear de Rezaei (2015), e aplicá-la aqui daria um número sem
  /// significado.
  final double xi;

  /// O critério declarado mais importante recebeu de fato o maior peso.
  final bool ordemPreservada;

  /// Vale pedir ao respondente que revise as respostas.
  ///
  /// Quem decide isso é o servidor, e de propósito: a regra é metodológica.
  /// O app mostra o aviso, não reinventa o critério — e em particular não
  /// aplica limiar sobre o ξ, que foi medido e não separa os casos.
  final bool mereceRevisao;
}
