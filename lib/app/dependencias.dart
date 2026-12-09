import '../dados/api/cliente_http_de_rede.dart';
import '../dados/api/configuracao_da_api.dart';
import '../dados/localizacao/servico_de_localizacao_geolocator.dart';
import '../dados/persistencia/deposito_da_lista_em_preferencias.dart';
import '../dados/persistencia/deposito_de_prioridades_em_preferencias.dart';
import '../dados/repositorios/repositorio_de_classes_http.dart';
import '../dados/repositorios/repositorio_de_origens_http.dart';
import '../dados/repositorios/repositorio_de_pesos_http.dart';
import '../dados/repositorios/repositorio_de_produtos_http.dart';
import '../dados/repositorios/repositorio_de_recomendacoes_http.dart';
import '../dominio/casos_de_uso/buscar_no_catalogo.dart';
import '../dominio/casos_de_uso/buscar_produtos.dart';
import '../dominio/casos_de_uso/catalogo_de_classes.dart';
import '../dominio/casos_de_uso/elicitar_pesos.dart';
import '../dominio/casos_de_uso/listar_origens.dart';
import '../dominio/casos_de_uso/obter_localizacao.dart';
import '../dominio/casos_de_uso/recomendar_mercados.dart';
import '../dominio/repositorios/deposito_da_lista.dart';
import '../dominio/repositorios/deposito_de_prioridades.dart';
import '../dominio/repositorios/repositorio_de_classes.dart';
import '../dominio/repositorios/repositorio_de_origens.dart';
import '../dominio/repositorios/repositorio_de_pesos.dart';
import '../dominio/repositorios/repositorio_de_produtos.dart';
import '../dominio/repositorios/repositorio_de_recomendacoes.dart';
import '../dominio/repositorios/servico_de_localizacao.dart';

/// Raiz de composicao: o unico lugar do app que decide quem e a implementacao
/// concreta de cada contrato.
///
/// Nao e um service locator. Nao existe `Dependencias.instancia` estatica, e
/// nada aqui e acessivel de qualquer ponto do codigo — as dependencias descem
/// pela arvore de widgets. A diferenca importa: com localizador global,
/// qualquer classe pode puxar o que quiser e o grafo de dependencias some da
/// assinatura dos construtores; num teste, o proprio localizador precisa ser
/// montado antes de qualquer coisa.
class Dependencias {
  Dependencias._({
    required this.buscarProdutos,
    required this.buscarNoCatalogo,
    required this.catalogoDeClasses,
    required this.recomendarMercados,
    required this.obterLocalizacao,
    required this.listarOrigens,
    required this.elicitarPesos,
    required this.depositoDaLista,
    required this.depositoDePrioridades,
    required void Function() aoEncerrar,
  }) : _aoEncerrar = aoEncerrar;

  /// Monta o grafo de producao.
  factory Dependencias.padrao({ConfiguracaoDaApi? configuracao}) {
    final http = ClienteHttpDeRede(
      configuracao: configuracao ?? const ConfiguracaoDaApi(),
    );
    return Dependencias.de(
      produtos: RepositorioDeProdutosHttp(http),
      classes: RepositorioDeClassesHttp(http),
      recomendacoes: RepositorioDeRecomendacoesHttp(http),
      localizacao: const ServicoDeLocalizacaoGeolocator(),
      origens: RepositorioDeOrigensHttp(http),
      pesos: RepositorioDePesosHttp(http),
      depositoDaLista: const DepositoDaListaEmPreferencias(),
      depositoDePrioridades: const DepositoDePrioridadesEmPreferencias(),
      aoEncerrar: http.fechar,
    );
  }

  /// Monta o grafo com implementacoes escolhidas por quem chama. E o ponto de
  /// entrada dos testes: dubles entram aqui e nenhum outro arquivo muda.
  factory Dependencias.de({
    required RepositorioDeProdutos produtos,
    required RepositorioDeClasses classes,
    required RepositorioDeRecomendacoes recomendacoes,
    required ServicoDeLocalizacao localizacao,
    required RepositorioDeOrigens origens,
    required RepositorioDePesos pesos,
    required DepositoDaLista depositoDaLista,
    required DepositoDePrioridades depositoDePrioridades,
    void Function()? aoEncerrar,
  }) {
    return Dependencias._(
      buscarProdutos: BuscarProdutos(produtos),
      buscarNoCatalogo: BuscarNoCatalogo(produtos, classes),
      catalogoDeClasses: CatalogoDeClasses(classes),
      recomendarMercados: RecomendarMercados(recomendacoes),
      obterLocalizacao: ObterLocalizacao(localizacao),
      listarOrigens: ListarOrigens(origens),
      elicitarPesos: ElicitarPesos(pesos),
      depositoDaLista: depositoDaLista,
      depositoDePrioridades: depositoDePrioridades,
      aoEncerrar: aoEncerrar ?? _nadaAFechar,
    );
  }

  static void _nadaAFechar() {}

  final void Function() _aoEncerrar;

  /// A apresentacao recebe casos de uso, nao repositorios: assim ela nao tem
  /// como pular as regras que os casos de uso aplicam.
  /// Busca so de SKU. CONTINUA EXISTINDO ao lado de `buscarNoCatalogo`, e nao
  /// por indecisao: ela e o caso de uso que o experimento da ADR-013 chama de
  /// "modo SKU", e manter os dois lado a lado no app e o que permite comparar
  /// as duas buscas sem recompilar — do mesmo jeito que `WeightedScoring` e os
  /// baselines convivem no backend (ADR-006).
  final BuscarProdutos buscarProdutos;

  /// Busca de classes E de produtos sem classe, numa chamada so.
  final BuscarNoCatalogo buscarNoCatalogo;

  /// O catalogo inteiro, para a lista guardada trocar o retrato velho das
  /// classes pelo atual na abertura do app.
  final CatalogoDeClasses catalogoDeClasses;
  final RecomendarMercados recomendarMercados;
  final ObterLocalizacao obterLocalizacao;
  final ListarOrigens listarOrigens;
  final ElicitarPesos elicitarPesos;

  /// Os dois depositos sao as unicas dependencias que a apresentacao recebe
  /// como repositorio e nao como caso de uso. Nao ha regra de negocio a aplicar
  /// entre a tela e o disco: um caso de uso aqui seria so uma camada que
  /// repassa. A validacao do que foi gravado e da camada de dados, nao do
  /// dominio — ela existe porque o armazenamento local nao da garantia, e nao
  /// porque alguma regra do negocio precisa ser aplicada.
  final DepositoDaLista depositoDaLista;
  final DepositoDePrioridades depositoDePrioridades;

  void encerrar() => _aoEncerrar();
}
