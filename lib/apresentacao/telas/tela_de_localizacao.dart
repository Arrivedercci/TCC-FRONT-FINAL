import 'package:flutter/material.dart';

import '../../app/escopo_do_app.dart';
import '../../app/rotas.dart';
import '../../core/resultado.dart';
import '../estado/controlador_de_recomendacao.dart';
import '../tema/cores.dart';
import '../widgets/avisos.dart';
import '../widgets/botoes.dart';

/// Origem e raio da consulta.
class TelaDeLocalizacao extends StatelessWidget {
  const TelaDeLocalizacao({super.key});

  @override
  Widget build(BuildContext context) {
    final recomendacao = EscopoDoApp.de(context).recomendacao;

    return Scaffold(
      appBar: AppBar(title: const Text('Onde você está')),
      body: SafeArea(
        top: false,
        child: ListenableBuilder(
          listenable: recomendacao,
          builder: (context, _) => _Conteudo(controlador: recomendacao),
        ),
      ),
    );
  }
}

class _Conteudo extends StatelessWidget {
  const _Conteudo({required this.controlador});

  final ControladorDeRecomendacao controlador;

  @override
  Widget build(BuildContext context) {
    final estilos = Theme.of(context).textTheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 4, 20, 18),
          child: Text(
            'A distância entra no cálculo com peso próprio. Sem um ponto de '
            'partida, o ranking vira só preço.',
            style: estilos.bodySmall,
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: BotaoPrimario(
            rotulo: controlador.temOrigem
                ? 'Localização obtida'
                : 'Usar minha localização',
            icone: controlador.temOrigem
                ? Icons.check_circle_outline
                : Icons.my_location,
            aoTocar: controlador.localizando
                ? null
                : () => _localizar(context, controlador),
          ),
        ),
        if (controlador.localizando)
          const Padding(
            padding: EdgeInsets.only(top: 14),
            child: Center(
              child: SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(strokeWidth: 2),
              ),
            ),
          ),
        const SizedBox(height: 26),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: _SeletorDeRaio(controlador: controlador),
        ),
        const SizedBox(height: 22),
        const Padding(
          padding: EdgeInsets.symmetric(horizontal: 20),
          child: Aviso(
            icone: Icons.lock_outline,
            texto: 'Sua localização não é guardada. Ela serve para calcular '
                'as distâncias desta consulta e é descartada junto com a '
                'resposta — não vai para o banco nem para os registros.',
          ),
        ),
        const Spacer(),
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
          child: BotaoPrimario(
            rotulo: 'Ver mercados',
            cor: Cores.tinta,
            aoTocar: controlador.temOrigem
                ? () => Rotas.abrirRanking(context)
                : null,
          ),
        ),
      ],
    );
  }

  Future<void> _localizar(
    BuildContext context,
    ControladorDeRecomendacao controlador,
  ) async {
    final resultado = await controlador.localizar();
    if (!context.mounted) return;
    if (resultado case Falha(:final erro)) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(erro.mensagem)));
    }
  }
}

class _SeletorDeRaio extends StatelessWidget {
  const _SeletorDeRaio({required this.controlador});

  final ControladorDeRecomendacao controlador;

  @override
  Widget build(BuildContext context) {
    final estilos = Theme.of(context).textTheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Raio de busca',
          style: estilos.bodySmall?.copyWith(
            fontWeight: FontWeight.w600,
            color: Cores.tintaMedia,
          ),
        ),
        const SizedBox(height: 9),
        Row(
          children: [
            for (final raio in ControladorDeRecomendacao.raiosOferecidos)
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: _Opcao(
                    rotulo: '${raio.toStringAsFixed(0)} km',
                    selecionada: controlador.raioKm == raio,
                    aoTocar: () => controlador.definirRaio(raio),
                  ),
                ),
              ),
          ],
        ),
        const SizedBox(height: 9),
        Text(
          'A base coletada cobre 3 km. Acima disso, o resultado fica '
          'incompleto sem avisar que está.',
          style: estilos.bodySmall,
        ),
      ],
    );
  }
}

class _Opcao extends StatelessWidget {
  const _Opcao({
    required this.rotulo,
    required this.selecionada,
    required this.aoTocar,
  });

  final String rotulo;
  final bool selecionada;
  final VoidCallback aoTocar;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      selected: selecionada,
      button: true,
      child: SizedBox(
        height: 46,
        child: selecionada
            ? FilledButton(
                onPressed: aoTocar,
                style: _estilo(Cores.verde, Colors.white),
                child: Text(rotulo),
              )
            : OutlinedButton(
                onPressed: aoTocar,
                style: OutlinedButton.styleFrom(
                  backgroundColor: Cores.superficie,
                  foregroundColor: Cores.tintaSuave,
                  side: const BorderSide(color: Cores.borda),
                  padding: EdgeInsets.zero,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
                child: Text(rotulo),
              ),
      ),
    );
  }

  ButtonStyle _estilo(Color fundo, Color frente) => FilledButton.styleFrom(
        backgroundColor: fundo,
        foregroundColor: frente,
        padding: EdgeInsets.zero,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      );
}
