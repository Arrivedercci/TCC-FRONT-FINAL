import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../core/resultado.dart';
import '../../dominio/casos_de_uso/buscar_no_catalogo.dart';
import 'estado_de_carga.dart';

/// Busca no catalogo, com espera antes de consultar.
///
/// MUDOU EM 10/11: buscava so produtos e passou a buscar CLASSES e produtos
/// sem classe (`BuscarNoCatalogo`). O controlador nao sabe que sao dois
/// endpoints — isso e problema do caso de uso —, e a tela recebe um
/// `ResultadoDaBusca` com as duas secoes separadas.
class ControladorDeBusca extends ChangeNotifier {
  ControladorDeBusca(this._buscar);

  /// Tempo de digitacao parada antes de consultar. Sem isso, "manteiga"
  /// dispara oito consultas e a ultima pode chegar antes da penultima.
  static const Duration esperaAoDigitar = Duration(milliseconds: 350);

  final BuscarNoCatalogo _buscar;

  EstadoDeCarga<ResultadoDaBusca> _estado = const Ocioso();
  Timer? _agendamento;
  int _consultaAtual = 0;
  String _termo = '';

  EstadoDeCarga<ResultadoDaBusca> get estado => _estado;

  String get termo => _termo;

  void digitou(String termo) {
    _termo = termo;
    _agendamento?.cancel();
    if (termo.trim().length < BuscarNoCatalogo.tamanhoMinimoDoTermo) {
      _publicar(const Ocioso());
      return;
    }
    _agendamento = Timer(esperaAoDigitar, buscarAgora);
  }

  Future<void> buscarAgora() async {
    _agendamento?.cancel();
    final consulta = ++_consultaAtual;
    _publicar(const Carregando());

    final resultado = await _buscar(_termo);

    // Resposta de uma consulta que ja foi substituida e descartada: senao o
    // resultado de "leit" sobrescreveria o de "leite" ao chegar atrasado.
    if (consulta != _consultaAtual) return;

    _publicar(
      switch (resultado) {
        Sucesso(:final valor) => Pronto(valor),
        Falha(:final erro) => ComErro(erro),
      },
    );
  }

  void limpar() {
    _agendamento?.cancel();
    _termo = '';
    _publicar(const Ocioso());
  }

  void _publicar(EstadoDeCarga<ResultadoDaBusca> novo) {
    _estado = novo;
    notifyListeners();
  }

  @override
  void dispose() {
    _agendamento?.cancel();
    super.dispose();
  }
}
