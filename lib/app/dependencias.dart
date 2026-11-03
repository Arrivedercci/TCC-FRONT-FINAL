import '../dados/api/cliente_http_de_rede.dart';
import '../dados/api/configuracao_da_api.dart';
import '../dados/localizacao/servico_de_localizacao_geolocator.dart';
import '../dados/persistencia/deposito_da_lista_em_preferencias.dart';
import '../dados/repositorios/repositorio_de_origens_http.dart';
import '../dados/repositorios/repositorio_de_pesos_http.dart';
import '../dados/repositorios/repositorio_de_produtos_http.dart';
import '../dados/repositorios/repositorio_de_recomendacoes_http.dart';
import '../dominio/casos_de_uso/buscar_produtos.dart';
import '../dominio/casos_de_uso/elicitar_pesos.dart';
import '../dominio/casos_de_uso/listar_origens.dart';
import '../dominio/casos_de_uso/obter_localizacao.dart';
import '../dominio/casos_de_uso/recomendar_mercados.dart';
import '../dominio/repositorios/deposito_da_lista.dart';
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
    required this.recomendarMercados,
    required this.obterLocalizacao,
    required this.listarOrigens,
    required this.elicitarPesos,
    required this.depositoDaLista,
    required void Function() aoEncerrar,
  }) : _aoEncerrar = aoEncerrar;

  /// Monta o grafo de producao.
  factory Dependencias.padrao({ConfiguracaoDaApi? configuracao}) {
    final http = ClienteHttpDeRede(
      configuracao: configuracao ?? const ConfiguracaoDaApi(),
    );
    return Dependencias.de(
      produtos: RepositorioDeProdutosHttp(http),
      recomendacoes: RepositorioDeRecomendacoesHttp(http),
      localizacao: const ServicoDeLocalizacaoGeolocator(),
      origens: RepositorioDeOrigensHttp(http),
      pesos: RepositorioDePesosHttp(http),
      deposito: const DepositoDaListaEmPreferencias(),
      aoEncerrar: http.fechar,
    );
  }

  /// Monta o grafo com implementacoes escolhidas por quem chama. E o ponto de
  /// entrada dos testes: dubles entram aqui e nenhum outro arquivo muda.
  factory Dependencias.de({
    required RepositorioDeProdutos produtos,
    required RepositorioDeRecomendacoes recomendacoes,
    required ServicoDeLocalizacao localizacao,
    required RepositorioDeOrigens origens,
    required RepositorioDePesos pesos,
    required DepositoDaLista deposito,
    void Function()? aoEncerrar,
  }) {
    return Dependencias._(
      buscarProdutos: BuscarProdutos(produtos),
      recomendarMercados: RecomendarMercados(recomendacoes),
      obterLocalizacao: ObterLocalizacao(localizacao),
      listarOrigens: ListarOrigens(origens),
      elicitarPesos: ElicitarPesos(pesos),
      depositoDaLista: deposito,
      aoEncerrar: aoEncerrar ?? _nadaAFechar,
    );
  }

  static void _nadaAFechar() {}

  final void Function() _aoEncerrar;

  /// A apresentacao recebe casos de uso, nao repositorios: assim ela nao tem
  /// como pular as regras que os casos de uso aplicam.
  final BuscarProdutos buscarProdutos;
  final RecomendarMercados recomendarMercados;
  final ObterLocalizacao obterLocalizacao;
  final ListarOrigens listarOrigens;
  final ElicitarPesos elicitarPesos;

  /// Unica dependencia que a apresentacao recebe como repositorio e nao como
  /// caso de uso. Nao ha regra de negocio a aplicar entre a tela e o disco:
  /// um caso de uso aqui seria so uma camada que repassa.
  final DepositoDaLista depositoDaLista;

  void encerrar() => _aoEncerrar();
}
