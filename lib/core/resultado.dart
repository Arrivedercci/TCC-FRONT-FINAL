import 'erros.dart';

/// Um valor ou um erro, nunca os dois, nunca nenhum.
///
/// A alternativa seria lancar excecoes atraves das camadas. Excecao nao
/// aparece na assinatura: quem chama nao e obrigado a lembrar que ela existe,
/// e o compilador nao ajuda. Com um tipo selado, o `switch` da apresentacao
/// so compila quando trata os dois casos.
sealed class Resultado<T> {
  const Resultado();

  /// Aplica [aoSucesso] ao valor, preservando o erro. Evita desembrulhar e
  /// reembrulhar o resultado a cada passo da cadeia.
  Resultado<U> mapear<U>(U Function(T valor) aoSucesso) => switch (this) {
        Sucesso<T>(:final valor) => Sucesso<U>(aoSucesso(valor)),
        Falha<T>(:final erro) => Falha<U>(erro),
      };
}

final class Sucesso<T> extends Resultado<T> {
  const Sucesso(this.valor);

  final T valor;
}

final class Falha<T> extends Resultado<T> {
  const Falha(this.erro);

  final ErroDeAplicacao erro;
}
