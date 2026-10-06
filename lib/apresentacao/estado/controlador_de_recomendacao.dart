import 'package:flutter/foundation.dart';

import '../../core/resultado.dart';
import '../../dominio/casos_de_uso/obter_localizacao.dart';
import '../../dominio/casos_de_uso/recomendar_mercados.dart';
import '../../dominio/entidades/lista_de_compras.dart';
import '../../dominio/entidades/localizacao.dart';
import '../../dominio/entidades/pedido_de_recomendacao.dart';
import '../../dominio/entidades/recomendacao.dart';
import 'estado_de_carga.dart';

/// Origem, raio e resultado da consulta.
class ControladorDeRecomendacao extends ChangeNotifier {
  ControladorDeRecomendacao({
    required RecomendarMercados recomendarMercados,
    required ObterLocalizacao obterLocalizacao,
  })  : _recomendarMercados = recomendarMercados,
        _obterLocalizacao = obterLocalizacao;

  /// Raios oferecidos na tela. Tres e o padrao porque e ate onde a coleta
  /// manual chegou: oferecer dez daria uma resposta pobre com cara de
  /// resposta completa.
  static const List<double> raiosOferecidos = [1, 2, 3, 5];
  static const double raioPadrao = 3;

  final RecomendarMercados _recomendarMercados;
  final ObterLocalizacao _obterLocalizacao;

  /// A localizacao vive aqui e em nenhum outro lugar (ADR-008). Campo
  /// privado, sem getter que a exponha, sem escrita em disco, apagado em
  /// `dispose`. O que a tela pode saber e se existe uma origem, nao qual e.
  Coordenada? _origem;

  double _raioKm = raioPadrao;
  bool _localizando = false;
  EstadoDeCarga<Recomendacao> _estado = const Ocioso();
  int _itensConsultados = 0;

  bool get temOrigem => _origem != null;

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
      _origem = valor;
    }

    _localizando = false;
    notifyListeners();
    return resultado;
  }

  void definirOrigem(Coordenada coordenada) {
    _origem = coordenada;
    notifyListeners();
  }

  Future<void> consultar(ListaDeCompras lista) async {
    final origem = _origem;
    if (origem == null) return;

    _itensConsultados = lista.quantidadeDeProdutos;
    _estado = const Carregando();
    notifyListeners();

    final resultado = await _recomendarMercados(
      PedidoDeRecomendacao(lista: lista, origem: origem, raioKm: _raioKm),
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
    notifyListeners();
  }

  @override
  void dispose() {
    _origem = null;
    super.dispose();
  }
}
