import '../entidades/lista_de_compras.dart';

/// Onde a lista de compras sobrevive entre sessoes.
///
/// So a LISTA. Nao existe metodo para guardar origem nem pesos, e isso e
/// deliberado, como em `ServicoDeLocalizacao`:
///
/// - a coordenada do usuario nao e persistida (ADR-008);
/// - o vetor de pesos elicitado tambem nao, por outra razao: as RESPOSTAS do
///   BWM nao sao guardadas enquanto consentimento e parecer de CEP nao
///   estiverem resolvidos, e gravar o resultado sem as respostas seria gravar
///   o dado sem a procedencia dele.
///
/// A regra esta na forma do contrato, nao so num comentario.
///
/// Nenhum dos dois metodos falha. Persistencia aqui e conveniencia: perder a
/// lista e ruim, mas impedir alguem de montar uma lista porque o navegador
/// recusou o armazenamento seria pior. `ler` devolve lista vazia quando nao ha
/// nada ou quando o que ha nao da para ler; `gravar` absorve o erro.
abstract interface class DepositoDaLista {
  Future<ListaDeCompras> ler();

  Future<void> gravar(ListaDeCompras lista);
}
