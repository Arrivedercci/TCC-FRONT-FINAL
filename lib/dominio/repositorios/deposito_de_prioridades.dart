import '../../core/resultado.dart';
import '../entidades/prioridades.dart';

/// Onde as prioridades do usuário sobrevivem entre sessões — no próprio
/// aparelho, nunca no servidor.
///
/// ## Por que aqui há `Resultado` e em `DepositoDaLista` não
///
/// O depósito da lista não falha: ele absorve o erro e devolve lista vazia,
/// porque impedir alguém de montar uma lista porque o navegador recusou o
/// armazenamento seria pior do que perder a lista.
///
/// Aqui o cálculo é outro. Se a gravação falhar em silêncio, a tela diz
/// "usando suas prioridades, salvas neste aparelho" e na próxima abertura elas
/// não estão lá — o app teria feito uma promessa que não cumpriu. Quem chama
/// precisa saber, então o erro sobe.
///
/// ## O que cada caso significa
///
/// - **`carregar`** devolve `Falha` só quando o armazenamento em si não
///   respondeu (aba anônima, dados do site bloqueados). Dado presente mas
///   ilegível — corrompido, de outra versão do formato, com pesos que não
///   somam 1 — não é falha: é `Sucesso(PrioridadesPadrao())`, e o registro
///   ruim é apagado no caminho. A diferença importa porque "não consegui
///   olhar" e "olhei e não há nada aproveitável" levam a mensagens
///   diferentes, mesmo que o ranking resultante seja o mesmo.
/// - **`salvar`** e **`limpar`** devolvem o estado que passou a valer. Assim
///   quem chama adota o que veio em vez de recompor por conta própria, e nenhum
///   dos três métodos precisa de `Resultado<void>`.
///
/// Continua não existindo método para guardar localização: a coordenada não é
/// persistida (ADR-008), e isso está na forma do contrato, não num comentário.
abstract interface class DepositoDePrioridades {
  Future<Resultado<Prioridades>> carregar();

  Future<Resultado<Prioridades>> salvar(PrioridadesPersonalizadas prioridades);

  Future<Resultado<Prioridades>> limpar();
}
