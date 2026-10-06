import 'package:flutter/material.dart';

import '../tema/cores.dart';

/// Superficie padrao do app: papel branco, borda de um pixel, sem sombra.
class Cartao extends StatelessWidget {
  const Cartao({
    required this.filho,
    this.preenchimento = const EdgeInsets.all(16),
    this.destacado = false,
    this.fundo = Cores.superficie,
    this.aoTocar,
    super.key,
  });

  final Widget filho;
  final EdgeInsets preenchimento;

  /// Destaque por borda, nao por sombra nem por cor de fundo: assim o
  /// primeiro colocado se distingue sem que o cartao pareca outro tipo de
  /// elemento.
  final bool destacado;
  final Color fundo;
  final VoidCallback? aoTocar;

  @override
  Widget build(BuildContext context) {
    final decoracao = BoxDecoration(
      color: fundo,
      borderRadius: BorderRadius.circular(16),
      border: Border.all(
        color: destacado ? Cores.verde : Cores.borda,
        width: destacado ? 1.5 : 1,
      ),
    );

    final conteudo = Padding(padding: preenchimento, child: filho);

    if (aoTocar == null) {
      return DecoratedBox(decoration: decoracao, child: conteudo);
    }
    return Material(
      color: Colors.transparent,
      child: Ink(
        decoration: decoracao,
        child: InkWell(
          onTap: aoTocar,
          borderRadius: BorderRadius.circular(16),
          child: conteudo,
        ),
      ),
    );
  }
}
