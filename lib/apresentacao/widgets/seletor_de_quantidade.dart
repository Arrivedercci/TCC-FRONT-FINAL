import 'package:flutter/material.dart';

import '../tema/cores.dart';
import '../tema/tema_mercador.dart';

/// Menos, numero, mais. Cada botao tem 44 pixels de alvo.
class SeletorDeQuantidade extends StatelessWidget {
  const SeletorDeQuantidade({
    required this.quantidade,
    required this.rotuloDoProduto,
    required this.aoDiminuir,
    required this.aoAumentar,
    super.key,
  });

  final int quantidade;
  final String rotuloDoProduto;
  final VoidCallback aoDiminuir;
  final VoidCallback aoAumentar;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        border: Border.all(color: Cores.borda),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _Botao(
            icone: Icons.remove,
            // O leitor de tela precisa saber de qual produto e o botao: sem
            // isso, uma lista de sete itens vira sete "menos" identicos.
            descricao: 'Menos $rotuloDoProduto',
            aoTocar: aoDiminuir,
          ),
          ConstrainedBox(
            constraints: const BoxConstraints(minWidth: 24),
            child: Text(
              '$quantidade',
              textAlign: TextAlign.center,
              style: TemaMercador.numero(tamanho: 15),
            ),
          ),
          _Botao(
            icone: Icons.add,
            descricao: 'Mais $rotuloDoProduto',
            aoTocar: aoAumentar,
          ),
        ],
      ),
    );
  }
}

class _Botao extends StatelessWidget {
  const _Botao({
    required this.icone,
    required this.descricao,
    required this.aoTocar,
  });

  final IconData icone;
  final String descricao;
  final VoidCallback aoTocar;

  @override
  Widget build(BuildContext context) {
    return IconButton(
      onPressed: aoTocar,
      icon: Icon(icone, size: 18),
      color: Cores.tinta,
      tooltip: descricao,
      constraints: const BoxConstraints.tightFor(width: 44, height: 44),
      padding: EdgeInsets.zero,
      splashRadius: 22,
    );
  }
}
