import 'package:flutter/material.dart';

import '../tema/cores.dart';

/// Barra horizontal da nota final, de 0 a 1.
class BarraDeNota extends StatelessWidget {
  const BarraDeNota({required this.nota, this.destacada = false, super.key});

  final double nota;
  final bool destacada;

  @override
  Widget build(BuildContext context) {
    final fracao = nota.clamp(0.0, 1.0);
    return Semantics(
      // A barra sozinha nao diz nada a quem nao a enxerga.
      label: 'Nota ${(fracao * 100).round()} de 100',
      child: ClipRRect(
        borderRadius: BorderRadius.circular(999),
        child: LinearProgressIndicator(
          value: fracao,
          minHeight: 8,
          backgroundColor: Cores.trilha,
          valueColor: AlwaysStoppedAnimation<Color>(
            destacada ? Cores.verde : Cores.verdeMedio,
          ),
        ),
      ),
    );
  }
}
