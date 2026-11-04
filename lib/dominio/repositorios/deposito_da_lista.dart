import '../entidades/lista_de_compras.dart';

/// Onde a lista de compras sobrevive entre sessoes.
///
/// So a LISTA. Nao existe metodo para guardar origem, e isso e deliberado,
/// como em `ServicoDeLocalizacao`: a coordenada do usuario nao e persistida
/// (ADR-008). A regra esta na forma do contrato, nao so num comentario.
///
/// ATE 03/11 este comentario dizia que o vetor de pesos elicitado tambem
/// ficava fora, porque "as RESPOSTAS do BWM nao sao guardadas enquanto
/// consentimento e parecer de CEP nao estiverem resolvidos". O painel de
/// respondentes foi descartado, o BWM no app virou personalizacao e nao
/// coleta, e as prioridades passaram a ter o proprio contrato:
/// `DepositoDePrioridades`. Este aqui continua guardando so a lista — nao por
/// proibicao, mas porque lista e prioridades mudam por motivos diferentes e em
/// momentos diferentes.
///
/// Nenhum dos dois metodos falha. Persistencia aqui e conveniencia: perder a
/// lista e ruim, mas impedir alguem de montar uma lista porque o navegador
/// recusou o armazenamento seria pior. `ler` devolve lista vazia quando nao ha
/// nada ou quando o que ha nao da para ler; `gravar` absorve o erro.
abstract interface class DepositoDaLista {
  Future<ListaDeCompras> ler();

  Future<void> gravar(ListaDeCompras lista);
}
