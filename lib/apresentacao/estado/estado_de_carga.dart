import '../../core/erros.dart';

/// Os quatro estados possiveis de qualquer coisa que venha da rede.
///
/// Guardar `dados`, `carregando` e `erro` como tres campos soltos permite
/// combinacoes que nao existem — carregando e com erro ao mesmo tempo, dados
/// e erro juntos — e cada tela acaba inventando sua propria regra de
/// precedencia. Com um tipo selado, o estado e um so e o `switch` na tela
/// nao compila se esquecer um caso.
sealed class EstadoDeCarga<T> {
  const EstadoDeCarga();
}

final class Ocioso<T> extends EstadoDeCarga<T> {
  const Ocioso();
}

final class Carregando<T> extends EstadoDeCarga<T> {
  const Carregando();
}

final class Pronto<T> extends EstadoDeCarga<T> {
  const Pronto(this.dados);

  final T dados;
}

final class ComErro<T> extends EstadoDeCarga<T> {
  const ComErro(this.erro);

  final ErroDeAplicacao erro;
}
