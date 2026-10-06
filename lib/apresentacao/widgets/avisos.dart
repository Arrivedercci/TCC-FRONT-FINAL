import 'package:flutter/material.dart';

import '../../core/erros.dart';
import '../tema/cores.dart';

/// Caixa de informacao: fundo de papel mais escuro, sem cor de alerta.
class Aviso extends StatelessWidget {
  const Aviso({
    required this.texto,
    this.icone,
    this.titulo,
    super.key,
  });

  final String texto;
  final IconData? icone;
  final String? titulo;

  @override
  Widget build(BuildContext context) {
    final estilos = Theme.of(context).textTheme;
    return Container(
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: Cores.superficieTenue,
        border: Border.all(color: Cores.borda),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (icone != null) ...[
            Icon(icone, size: 18, color: Cores.verdeEscuro),
            const SizedBox(width: 11),
          ],
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (titulo != null) ...[
                  Text(titulo!, style: estilos.titleMedium),
                  const SizedBox(height: 6),
                ],
                Text(
                  texto,
                  style: estilos.bodySmall?.copyWith(color: Cores.tintaMedia),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Estado de erro com acao de repetir.
///
/// Recebe o ErroDeAplicacao inteiro, e nao uma String: assim a tela nao
/// precisa decidir como cada erro vira texto, e a mensagem fica com quem
/// conhece o erro.
class PainelDeErro extends StatelessWidget {
  const PainelDeErro({required this.erro, this.aoRepetir, super.key});

  final ErroDeAplicacao erro;
  final VoidCallback? aoRepetir;

  @override
  Widget build(BuildContext context) {
    final estilos = Theme.of(context).textTheme;
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        const Icon(Icons.cloud_off_outlined, size: 32, color: Cores.terracota),
        const SizedBox(height: 12),
        Text(
          erro.mensagem,
          textAlign: TextAlign.center,
          style: estilos.bodyMedium,
        ),
        if (aoRepetir != null) ...[
          const SizedBox(height: 14),
          TextButton(onPressed: aoRepetir, child: const Text('Tentar de novo')),
        ],
      ],
    );
  }
}
