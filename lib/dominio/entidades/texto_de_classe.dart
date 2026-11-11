import '../../core/texto.dart';

/// Caixa de nome para marca, reexportada para o dominio.
///
/// `core/texto.dart` ja faz o trabalho e e testado contra as 404 descricoes do
/// censo. Esta funcao existe para que `classe_de_produto.dart` dependa de um
/// nome que diz o que faz, em vez de importar `emCaixaDeNome` e deixar o leitor
/// descobrir por que uma entidade conhece formatacao de texto.
///
/// Por que formatar aqui e nao na tela: `MarcaDaClasse.rotulo` tem de dar o
/// mesmo texto em qualquer lugar que mostre a marca — folha de marcas, linha da
/// lista, tabela do detalhe —, e tres telas formatando por conta propria e
/// como as duas se desencontram.
String rotuloDeMarca(String bruto) => emCaixaDeNome(bruto);
