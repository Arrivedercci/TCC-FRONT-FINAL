import 'package:flutter/foundation.dart';

import '../../core/resultado.dart';
import '../../dominio/casos_de_uso/elicitar_pesos.dart';
import '../../dominio/entidades/comparacoes_bwm.dart';
import '../../dominio/entidades/pesos_elicitados.dart';
import '../../dominio/entidades/recomendacao.dart' show Criterio;
import 'estado_de_carga.dart';

/// Estado da elicitacao BWM. Vive com a tela de prioridades e morre com ela,
/// como o controlador de busca — nao e estado de app.
class ControladorDePrioridades extends ChangeNotifier {
  ControladorDePrioridades({
    required ElicitarPesos elicitarPesos,
    ComparacoesBwm? respostasAnteriores,
  }) : _elicitarPesos = elicitarPesos {
    if (respostasAnteriores != null) _repor(respostasAnteriores);
  }

  final ElicitarPesos _elicitarPesos;

  Criterio? _melhor;
  Criterio? _pior;
  int? _melhorSobreMedio;
  int? _melhorSobrePior;
  int? _medioSobrePior;
  EstadoDeCarga<PesosElicitados> _estado = const Ocioso();

  /// As respostas que o servidor de fato respondeu, quando respondeu.
  ///
  /// E este PAR (respostas, vetor) que a tela persiste. Guardar o vetor sem as
  /// respostas seria guardar o dado sem a procedencia dele; guardar respostas
  /// que nao foram as calculadas seria pior ainda, e e por isso que o campo e
  /// preenchido aqui dentro, no sucesso, e nao lido do formulario depois.
  ComparacoesBwm? _respostasCalculadas;

  Criterio? get melhor => _melhor;

  Criterio? get pior => _pior;

  /// O terceiro criterio, conhecido so depois de melhor e pior.
  Criterio? get medio {
    final melhor = _melhor;
    final pior = _pior;
    if (melhor == null || pior == null) return null;
    return Criterio.values
        .firstWhere((c) => c != melhor && c != pior);
  }

  int? get melhorSobreMedio => _melhorSobreMedio;

  int? get melhorSobrePior => _melhorSobrePior;

  int? get medioSobrePior => _medioSobrePior;

  EstadoDeCarga<PesosElicitados> get estado => _estado;

  ComparacoesBwm? get respostasCalculadas => _respostasCalculadas;

  /// As tres perguntas de escala so fazem sentido depois de saber qual criterio
  /// e o melhor e qual e o pior — elas comparam pares nomeados.
  bool get podeResponderEscala => medio != null;

  bool get completo =>
      podeResponderEscala &&
      _melhorSobreMedio != null &&
      _melhorSobrePior != null &&
      _medioSobrePior != null;

  void definirMelhor(Criterio criterio) {
    if (_melhor == criterio) return;
    _melhor = criterio;
    // Se o novo melhor era o pior, o pior volta a ficar em aberto.
    if (_pior == criterio) _pior = null;
    _limparEscala();
    notifyListeners();
  }

  void definirPior(Criterio criterio) {
    if (_pior == criterio) return;
    if (_melhor == criterio) return;
    _pior = criterio;
    _limparEscala();
    notifyListeners();
  }

  void definirMelhorSobreMedio(int valor) {
    _melhorSobreMedio = valor;
    notifyListeners();
  }

  void definirMelhorSobrePior(int valor) {
    _melhorSobrePior = valor;
    notifyListeners();
  }

  void definirMedioSobrePior(int valor) {
    _medioSobrePior = valor;
    notifyListeners();
  }

  Future<void> calcular() async {
    final comparacoes = _montar();
    if (comparacoes == null) return;

    _estado = const Carregando();
    notifyListeners();

    final resultado = await _elicitarPesos(comparacoes);
    _estado = switch (resultado) {
      Sucesso(:final valor) => Pronto(valor),
      Falha(:final erro) => ComErro(erro),
    };
    _respostasCalculadas =
        resultado is Sucesso<PesosElicitados> ? comparacoes : null;
    notifyListeners();
  }

  /// Repoe as respostas de uma elicitacao anterior, guardada no aparelho.
  ///
  /// Nao recalcula de propria iniciativa: o formulario abre preenchido e o
  /// botao de calcular ja habilitado. Mostrar o resultado antigo de cara
  /// pouparia um toque, mas diria "estes sao os seus pesos" sobre numeros que
  /// nao foram pedidos agora, e esconderia que ha algo a confirmar.
  void _repor(ComparacoesBwm respostas) {
    _melhor = respostas.melhor;
    _pior = respostas.pior;
    _melhorSobreMedio = respostas.melhorSobreMedio;
    _melhorSobrePior = respostas.melhorSobrePior;
    _medioSobrePior = respostas.medioSobrePior;
  }

  ComparacoesBwm? _montar() {
    final melhor = _melhor;
    final pior = _pior;
    final bm = _melhorSobreMedio;
    final bw = _melhorSobrePior;
    final mw = _medioSobrePior;
    if (melhor == null || pior == null || bm == null || bw == null || mw == null) {
      return null;
    }
    return ComparacoesBwm(
      melhor: melhor,
      pior: pior,
      melhorSobreMedio: bm,
      melhorSobrePior: bw,
      medioSobrePior: mw,
    );
  }

  /// Trocar o melhor ou o pior muda QUAIS pares as tres perguntas comparam.
  /// Manter os numeros seria guardar respostas dadas a outras perguntas — o
  /// tipo de erro que nao aparece na tela e sai no resultado.
  void _limparEscala() {
    _melhorSobreMedio = null;
    _melhorSobrePior = null;
    _medioSobrePior = null;
    _estado = const Ocioso();
    _respostasCalculadas = null;
  }
}
