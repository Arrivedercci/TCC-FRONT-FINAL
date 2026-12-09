import 'package:flutter_test/flutter_test.dart';
import 'package:mercador_app/core/erros.dart';
import 'package:mercador_app/core/resultado.dart';
import 'package:mercador_app/dominio/casos_de_uso/catalogo_de_classes.dart';
import 'package:mercador_app/dominio/entidades/chave_da_lista.dart';
import 'package:mercador_app/dominio/entidades/classe_de_produto.dart';
import 'package:mercador_app/dominio/entidades/lista_de_compras.dart';
import 'package:mercador_app/dominio/entidades/produto.dart';
import 'package:mercador_app/dominio/repositorios/repositorio_de_classes.dart';

/// O retrato VELHO: gravado antes da migração V3, sem apresentação nenhuma.
const _velha = ClasseDeProduto(
  slug: 'leite-uht-integral-1l',
  rotulo: 'Leite UHT integral 1 L',
  membros: [
    MarcaDaClasse(gtin: 7898403782387, marca: 'Betânia'),
    MarcaDaClasse(gtin: 7898403780130, marca: 'Betânia'),
    MarcaDaClasse(gtin: 7898215151708, marca: 'Piracanjuba'),
  ],
);

/// O que o servidor manda depois da carga: a mesma classe, com o texto curado.
const _nova = ClasseDeProduto(
  slug: 'leite-uht-integral-1l',
  rotulo: 'Leite UHT integral 1 L',
  membros: [
    MarcaDaClasse(
      gtin: 7898403782387,
      marca: 'Betânia',
      apresentacao: 'integral 1 L com tampa',
    ),
    MarcaDaClasse(
      gtin: 7898403780130,
      marca: 'Betânia',
      apresentacao: 'integral 1 L',
    ),
    MarcaDaClasse(
      gtin: 7898215151708,
      marca: 'Piracanjuba',
      apresentacao: 'integral 1 L',
    ),
  ],
);

const _manteiga = Produto(gtin: 7896331100051, descricao: 'MANTEIGA AVIACAO 200G');

ItemPorClasse _chaveDe(ListaDeCompras lista) =>
    lista.itemDe('leite-uht-integral-1l')!.chave as ItemPorClasse;

class _Catalogo implements RepositorioDeClasses {
  _Catalogo(this._resposta);

  final Resultado<List<ClasseDeProduto>> _resposta;
  String? termoRecebido;

  @override
  Future<Resultado<List<ClasseDeProduto>>> buscarPorTermo(String termo) async {
    termoRecebido = termo;
    return _resposta;
  }
}

void main() {
  group('atualizar o retrato das classes', () {
    test('a classe guardada recebe a apresentação que o servidor passou a ter',
        () {
      // O caso real: item adicionado antes da V3. Sem isto ele mostraria duas
      // marcas "Betânia" indistinguíveis para sempre, mesmo com o servidor já
      // mandando o texto.
      final lista = const ListaDeCompras.vazia()
          .adicionarClasse(_velha, quantidade: 6)
          .atualizarClasses({'leite-uht-integral-1l': _nova});

      final classe = _chaveDe(lista).classe;
      expect(classe.distincaoDe(7898403782387), 'integral 1 L com tampa');
      expect(classe.distincaoDe(7898403780130), 'integral 1 L');
    });

    test('a quantidade e a restrição de marcas sobrevivem', () {
      final lista = const ListaDeCompras.vazia()
          .adicionarClasse(_velha, aceitos: {7898403782387}, quantidade: 6)
          .atualizarClasses({'leite-uht-integral-1l': _nova});

      expect(lista.itemDe('leite-uht-integral-1l')!.quantidade, 6);
      expect(_chaveDe(lista).gtinsAceitos, {7898403782387});
    });

    test('marca aceita que sumiu da classe não leva o item junto', () {
      // A curadoria de 10/11 tirou cinco GTINs de suas classes. Quem tivesse
      // restringido a um deles ficaria com conjunto aceito vazio, que o
      // construtor trata como "todas": a pessoa escolheu a CLASSE, e foi a
      // restrição que ficou sem sentido.
      const semOEscolhido = ClasseDeProduto(
        slug: 'leite-uht-integral-1l',
        rotulo: 'Leite UHT integral 1 L',
        membros: [MarcaDaClasse(gtin: 7898215151708, marca: 'Piracanjuba')],
      );

      final lista = const ListaDeCompras.vazia()
          .adicionarClasse(_velha, aceitos: {7898403782387})
          .atualizarClasses({'leite-uht-integral-1l': semOEscolhido});

      expect(_chaveDe(lista).gtinsAceitos, {7898215151708});
    });

    test('classe ausente do catálogo fica como está', () {
      // Rede ruim ou servidor antigo. Apagar o item do usuário por causa disso
      // perderia muito mais que manter um retrato velho.
      final lista =
          const ListaDeCompras.vazia().adicionarClasse(_velha, quantidade: 2);

      final depois = lista.atualizarClasses({'outra-classe': _nova});

      expect(depois.itemDe('leite-uht-integral-1l')!.quantidade, 2);
      expect(_chaveDe(depois).classe.distincaoDe(7898403782387), isNull);
    });

    test('catálogo vazio não cria lista nova', () {
      final lista = const ListaDeCompras.vazia().adicionarClasse(_velha);

      // Identidade e não igualdade: o controlador só notifica quando a lista
      // troca de identidade, e uma atualização que não muda nada não deve
      // repintar a tela nem regravar o disco.
      expect(identical(lista.atualizarClasses(const {}), lista), isTrue);
    });

    test('item de SKU passa intacto', () {
      final lista = const ListaDeCompras.vazia().adicionar(_manteiga);

      final depois =
          lista.atualizarClasses({'leite-uht-integral-1l': _nova});

      expect(depois.itemDe('7896331100051')!.produto, _manteiga);
    });
  });

  group('catálogo de classes', () {
    test('pede o catálogo inteiro, sem termo, e indexa por slug', () async {
      final repositorio = _Catalogo(const Sucesso([_nova]));

      final catalogo = await CatalogoDeClasses(repositorio)();

      expect(repositorio.termoRecebido, '');
      expect(catalogo.keys, ['leite-uht-integral-1l']);
    });

    test('classe sem membro fica de fora', () async {
      const vazia = ClasseDeProduto(
        slug: 'farinha-mandioca-1kg',
        rotulo: 'Farinha de mandioca 1 kg',
        membros: [],
      );

      final catalogo =
          await CatalogoDeClasses(_Catalogo(const Sucesso([vazia])))();

      // Trocar o retrato por uma classe sem membro deixaria o item impossível
      // de consultar: o domínio recusa conjunto aceito vazio.
      expect(catalogo, isEmpty);
    });

    test('falha de rede devolve mapa vazio, não erro', () async {
      // A lista já está na tela com o retrato de antes. Uma caixa de erro
      // sobre uma atualização que ninguém pediu seria ruído.
      final catalogo =
          await CatalogoDeClasses(_Catalogo(const Falha(SemConexao())))();

      expect(catalogo, isEmpty);
    });
  });
}
