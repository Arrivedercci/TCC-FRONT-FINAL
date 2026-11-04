import 'package:flutter/widgets.dart';

import '../apresentacao/estado/controlador_da_lista.dart';
import '../apresentacao/estado/controlador_de_prioridades_em_uso.dart';
import '../apresentacao/estado/controlador_de_recomendacao.dart';
import 'dependencias.dart';

/// Leva as dependencias e os tres controladores de vida longa arvore abaixo.
///
/// O controlador de busca nao esta aqui de proposito: ele pertence a uma tela
/// so e morre com ela. Estado que vive mais do que precisa e vazamento. O
/// mesmo vale para `ControladorDePrioridades`, o formulario BWM — o que esta
/// aqui e `ControladorDePrioridadesEmUso`, que e outra coisa: o vetor que
/// vale agora, consultado pela tela inicial, pelo ranking e pelo pedido.
class EscopoDoApp extends InheritedWidget {
  const EscopoDoApp({
    required this.dependencias,
    required this.lista,
    required this.recomendacao,
    required this.prioridades,
    required super.child,
    super.key,
  });

  final Dependencias dependencias;
  final ControladorDaLista lista;
  final ControladorDeRecomendacao recomendacao;
  final ControladorDePrioridadesEmUso prioridades;

  static EscopoDoApp de(BuildContext context) {
    final escopo = context.dependOnInheritedWidgetOfExactType<EscopoDoApp>();
    assert(escopo != null, 'EscopoDoApp nao encontrado acima desta tela');
    return escopo!;
  }

  /// As instancias sao criadas uma vez no estado do app e nunca trocadas, por
  /// isso nada aqui obriga a reconstruir.
  @override
  bool updateShouldNotify(EscopoDoApp anterior) => false;
}
