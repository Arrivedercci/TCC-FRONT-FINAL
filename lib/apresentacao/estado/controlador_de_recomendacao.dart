import 'package:flutter/foundation.dart';

import '../../core/resultado.dart';
import '../../dominio/casos_de_uso/listar_origens.dart';
import '../../dominio/casos_de_uso/obter_localizacao.dart';
import '../../dominio/casos_de_uso/recomendar_mercados.dart';
import '../../dominio/entidades/lista_de_compras.dart';
import '../../dominio/entidades/localizacao.dart';
import '../../dominio/entidades/origem_sugerida.dart';
import '../../dominio/entidades/pedido_de_recomendacao.dart';
import '../../dominio/entidades/recomendacao.dart';
import 'estado_de_carga.dart';

/// Origem, raio e resultado da consulta.
class ControladorDeRecomendacao extends ChangeNotifier {
  ControladorDeRecomendacao({
    required RecomendarMercados recomendarMercados,
    required ObterLocalizacao obterLocalizacao,
    required ListarOrigens listarOrigens,
    required Pesos? Function() pesosEmUso,
  })  : _recomendarMercados = recomendarMercados,
        _obterLocalizacao = obterLocalizacao,
        _listarOrigens = listarOrigens,
        _pesosEmUso = pesosEmUso;

  /// Raios oferecidos na tela. Tres e o padrao porque e ate onde a coleta
  /// manual chegou: oferecer dez daria uma resposta pobre com cara de
  /// resposta completa.
  static const List<double> raiosOferecidos = [1, 2, 3, 5];
  static const double raioPadrao = 3;

  /// O centro da area coletada. Nao e a localizacao de ninguem: e o endereco
  /// da propria base, o ponto a partir do qual os 3 km foram levantados. Por
  /// isso pode ser constante no codigo sem ferir o ADR-008 — nao ha nada de
  /// pessoal para nao persistir.
  ///
  /// Existe porque a geolocalizacao do navegador so funciona em contexto
  /// seguro (https ou localhost). Enquanto o deploy estiver em http, "usar
  /// minha localizacao" falha antes mesmo de pedir permissao, e sem origem a
  /// distancia sai do calculo e o ranking vira so preco. Este caminho mantem
  /// o app demonstravel sem fingir saber onde o usuario esta.
  ///
  /// Centro do recorte do censo de 10/11/2026 (o centro do proprio portal,
  /// ~210 m do de 30/09, que era -12.964803 / -38.4369663).
  static const Coordenada origemDeReferencia =
      Coordenada(latitude: -12.9666632, longitude: -38.4373196);

  final RecomendarMercados _recomendarMercados;
  final ObterLocalizacao _obterLocalizacao;
  final ListarOrigens _listarOrigens;

  /// De onde sai o vetor de pesos do pedido, perguntado na hora de consultar.
  ///
  /// Este controlador NAO e dono das prioridades: quem e
  /// `ControladorDePrioridadesEmUso`, que sabe tambem o que esta gravado no
  /// aparelho. Receber uma funcao em vez de uma copia do vetor evita dois donos
  /// do mesmo dado — e receber no construtor, em vez de aceitar os pesos como
  /// parametro de `consultar`, faz com que nenhum dos tres lugares que
  /// consultam possa esquecer de passa-los e cair no padrao em silencio.
  final Pesos? Function() _pesosEmUso;

  /// A localizacao vive aqui e em nenhum outro lugar (ADR-008). Campo
  /// privado, sem getter que a exponha, sem escrita em disco, apagado em
  /// `dispose`. O que a tela pode saber e se existe uma origem, nao qual e.
  Coordenada? _origem;

  /// Qual bairro foi escolhido, quando a origem veio do seletor.
  ///
  /// Nao e a localizacao do usuario: e a opcao que ele declarou, e o seletor
  /// precisa dela para mostrar o que esta selecionado. Segue a mesma regra do
  /// ADR-008 — vive em memoria, morre junto com a origem e nunca e gravada.
  /// Quando a origem vem do aparelho ou de um ponto fixo, fica nulo.
  String? _bairroDaOrigem;

  EstadoDeCarga<List<OrigemSugerida>> _origens = const Ocioso();

  double _raioKm = raioPadrao;
  bool _localizando = false;
  EstadoDeCarga<Recomendacao> _estado = const Ocioso();
  int _itensConsultados = 0;

  bool get temOrigem => _origem != null;

  String? get bairroDaOrigem => _bairroDaOrigem;

  EstadoDeCarga<List<OrigemSugerida>> get origens => _origens;

  double get raioKm => _raioKm;

  bool get localizando => _localizando;

  EstadoDeCarga<Recomendacao> get estado => _estado;

  /// Quantos produtos havia na lista consultada. A completude volta como
  /// fracao; sem o total, "0,875" nao vira "7 de 8".
  int get itensConsultados => _itensConsultados;

  void definirRaio(double km) {
    if (_raioKm == km) return;
    _raioKm = km;
    notifyListeners();
  }

  /// Pede a posicao ao aparelho. Devolve o erro para a tela decidir o que
  /// dizer — negar localizacao nao e falha de consulta, e um caminho
  /// alternativo (informar o CEP).
  Future<Resultado<Coordenada>> localizar() async {
    _localizando = true;
    notifyListeners();

    final resultado = await _obterLocalizacao();
    if (resultado case Sucesso(:final valor)) {
      _adotar(valor, null);
    }

    _localizando = false;
    notifyListeners();
    return resultado;
  }

  void definirOrigem(Coordenada coordenada) {
    _adotar(coordenada, null);
    notifyListeners();
  }

  /// Adota o centro da area coletada como origem. E o ultimo recurso: usado
  /// quando a geolocalizacao nao esta disponivel E a lista de bairros nao
  /// carregou, caso em que o app ficaria sem nenhuma origem possivel.
  void usarOrigemDeReferencia() => definirOrigem(origemDeReferencia);

  /// Adota o bairro escolhido no seletor.
  void escolherOrigem(OrigemSugerida origem) {
    _adotar(origem.coordenada, origem.bairro);
    notifyListeners();
  }

  /// Carrega os bairros oferecidos. Idempotente a chamadas repetidas enquanto
  /// uma esta em curso ou ja deu certo: a tela pode chamar no `initState` sem
  /// se preocupar com reconstrucoes.
  Future<void> carregarOrigens() async {
    if (_origens is Carregando || _origens is Pronto) return;

    _origens = const Carregando();
    notifyListeners();

    final resultado = await _listarOrigens();
    _origens = switch (resultado) {
      Sucesso(:final valor) => Pronto(valor),
      Falha(:final erro) => ComErro(erro),
    };
    notifyListeners();
  }

  /// Unico ponto que escreve a origem, para que origem e bairro nunca saiam de
  /// sincronia — um bairro selecionado apontando para outra coordenada seria
  /// um erro invisivel na tela.
  void _adotar(Coordenada coordenada, String? bairro) {
    _origem = coordenada;
    _bairroDaOrigem = bairro;
  }

  Future<void> consultar(ListaDeCompras lista) async {
    final origem = _origem;
    if (origem == null) return;

    _itensConsultados = lista.quantidadeDeProdutos;
    _estado = const Carregando();
    notifyListeners();

    final resultado = await _recomendarMercados(
      PedidoDeRecomendacao(
        lista: lista,
        origem: origem,
        raioKm: _raioKm,
        pesos: _pesosEmUso(),
      ),
    );

    _estado = switch (resultado) {
      Sucesso(:final valor) => Pronto(valor),
      Falha(:final erro) => ComErro(erro),
    };
    notifyListeners();
  }

  /// Apaga a origem sem apagar o resultado ja obtido. Usado ao sair do fluxo:
  /// o ranking continua na tela, a coordenada nao fica na memoria.
  void esquecerLocalizacao() {
    if (_origem == null) return;
    _origem = null;
    _bairroDaOrigem = null;
    notifyListeners();
  }

  @override
  void dispose() {
    _origem = null;
    _bairroDaOrigem = null;
    super.dispose();
  }
}
