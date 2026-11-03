import 'package:flutter/material.dart';

import '../tema/cores.dart';
import '../tema/tema_mercador.dart';

/// Altura minima de alvo de toque. 44 e o piso das diretrizes de
/// acessibilidade; abaixo disso o erro de toque cresce muito.
const double alturaDeToque = 52;

class BotaoPrimario extends StatelessWidget {
  const BotaoPrimario({
    required this.rotulo,
    required this.aoTocar,
    this.icone,
    this.cor = Cores.verde,
    super.key,
  });

  final String rotulo;
  final VoidCallback? aoTocar;
  final IconData? icone;
  final Color cor;

  @override
  Widget build(BuildContext context) {
    final estilo = FilledButton.styleFrom(
      backgroundColor: cor,
      foregroundColor: Colors.white,
      // Desabilitado nao pode parecer clicavel: fundo de borda, texto suave.
      disabledBackgroundColor: Cores.borda,
      disabledForegroundColor: Cores.tintaSuave,
      textStyle: const TextStyle(fontSize: 16).comPeso(FontWeight.w600),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
    );

    return SizedBox(
      width: double.infinity,
      height: alturaDeToque,
      // Passar um icone vazio para FilledButton.icon nao equivale a nao ter
      // icone: o construtor reserva o espaco e o vao do icone, e devolve uma
      // subclasse interna em vez de um FilledButton. Sem icone, botao simples.
      child: icone == null
          ? FilledButton(
              onPressed: aoTocar,
              style: estilo,
              child: Text(rotulo),
            )
          : FilledButton.icon(
              onPressed: aoTocar,
              style: estilo,
              icon: Icon(icone, size: 19),
              label: Text(rotulo),
            ),
    );
  }
}

class BotaoSecundario extends StatelessWidget {
  const BotaoSecundario({
    required this.rotulo,
    required this.aoTocar,
    super.key,
  });

  final String rotulo;
  final VoidCallback? aoTocar;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      height: alturaDeToque - 2,
      child: OutlinedButton(
        onPressed: aoTocar,
        style: OutlinedButton.styleFrom(
          backgroundColor: Cores.superficie,
          foregroundColor: Cores.tinta,
          side: const BorderSide(color: Cores.borda),
          textStyle: const TextStyle(fontSize: 15).comPeso(FontWeight.w600),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
        child: Text(rotulo),
      ),
    );
  }
}
