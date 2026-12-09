import '../../core/resultado.dart';
import '../entidades/classe_de_produto.dart';
import '../repositorios/repositorio_de_classes.dart';

/// O catalogo inteiro de classes, por slug.
///
/// Sao dez classes: uma chamada sem termo devolve todas as que tem ao menos
/// uma marca com preco na base. Existe para a lista guardada poder trocar o
/// retrato velho das classes pelo atual — ver
/// `ListaDeCompras.atualizarClasses`.
///
/// Falha devolve MAPA VAZIO e nao erro. Quem chama nao tem o que mostrar a
/// respeito: a lista ja esta na tela, com o retrato de antes, e uma caixa de
/// erro sobre uma atualizacao que o usuario nao pediu seria ruido. Mapa vazio
/// faz `atualizarClasses` nao mexer em nada.
class CatalogoDeClasses {
  const CatalogoDeClasses(this._classes);

  final RepositorioDeClasses _classes;

  Future<Map<String, ClasseDeProduto>> call() async {
    final resultado = await _classes.buscarPorTermo('');
    return switch (resultado) {
      Sucesso(:final valor) => {
          for (final classe in valor)
            if (classe.temMembros) classe.slug: classe,
        },
      Falha() => const {},
    };
  }
}
