import 'package:flutter/material.dart';

import 'app/dependencias.dart';
import 'app/mercador_app.dart';

/// Ponto de entrada: monta o grafo de dependencias e sobe o app. Nada de
/// regra de negocio mora aqui.
void main() {
  runApp(MercadorApp(dependencias: Dependencias.padrao()));
}
