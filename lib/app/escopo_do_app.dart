import 'package:flutter/widgets.dart';

import '../apresentacao/estado/controlador_da_lista.dart';
import '../apresentacao/estado/controlador_de_recomendacao.dart';
import 'dependencias.dart';

/// Leva as dependencias e os dois controladores de vida longa arvore abaixo.
///
/// O controlador de busca nao esta aqui de proposito: ele pertence a uma tela
/// so e morre com ela. Estado que vive mais do que precisa e vazamento.
class EscopoDoApp extends InheritedWidget {
  const EscopoDoApp({
    required this.dependencias,
    required this.lista,
    required this.recomendacao,
    required super.child,
    super.key,
  });

  final Dependencias dependencias;
  final ControladorDaLista lista;
  final ControladorDeRecomendacao recomendacao;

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
