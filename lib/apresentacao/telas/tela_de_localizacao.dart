import 'dart:async';

import 'package:flutter/material.dart';

import '../../app/escopo_do_app.dart';
import '../../app/rotas.dart';
import '../../core/resultado.dart';
import '../../dominio/entidades/origem_sugerida.dart';
import '../estado/controlador_de_recomendacao.dart';
import '../estado/estado_de_carga.dart';
import '../tema/cores.dart';
import '../tema/tema_mercador.dart';
import '../widgets/avisos.dart';
import '../widgets/botoes.dart';

/// Origem e raio da consulta.
class TelaDeLocalizacao extends StatefulWidget {
  const TelaDeLocalizacao({super.key});

  @override
  State<TelaDeLocalizacao> createState() => _TelaDeLocalizacaoState();
}

class _TelaDeLocalizacaoState extends State<TelaDeLocalizacao> {
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Em `didChangeDependencies` e nao em `initState`: o escopo vem de um
    // InheritedWidget, que nao pode ser lido em `initState`. O controlador
    // ignora chamadas repetidas, entao reconstruir a tela nao refaz a busca.
    unawaited(EscopoDoApp.de(context).recomendacao.carregarOrigens());
  }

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

    // O CONTEUDO ROLA, o rodape fica.
    //
    // Antes isto era um `Column` com `Spacer()` e nenhum widget de scroll — era
    // a unica tela do app sem scroll. `Spacer` exige altura limitada, entao o
    // conteudo nao rolava: quando passava da viewport ele era CORTADO, e o
    // botao do rodape saia da tela. O sintoma aparecia "depois de escolher a
    // localizacao" porque e ai que a tela fica mais alta — a lista de bairros
    // chega e traz o paragrafo de tres linhas sobre a origem aproximada.
    //
    // Rodape fixo e nao rolando com o resto: "Ver mercados" e a acao principal
    // da tela, e uma acao principal que exige rolar para ser encontrada e uma
    // acao escondida.
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Expanded(
          child: SingleChildScrollView(
            child: Column(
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
                const SizedBox(height: 18),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: _SeletorDeBairro(controlador: controlador),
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
                const SizedBox(height: 12),
              ],
            ),
          ),
        ),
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

/// Escolher um bairro em vez de entregar a localizacao.
///
/// Os pontos vem da propria base — todo estabelecimento tem bairro e
/// coordenada — e nao de geocodificacao de CEP. Isso evita depender de servico
/// de terceiros (pago acima de uma cota) e evita que o endereco aproximado do
/// usuario saia do sistema para ser convertido.
class _SeletorDeBairro extends StatelessWidget {
  const _SeletorDeBairro({required this.controlador});

  final ControladorDeRecomendacao controlador;

  @override
  Widget build(BuildContext context) {
    final estilos = Theme.of(context).textTheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Ou escolha um bairro',
          style: estilos.bodySmall
              ?.copyWith(color: Cores.tintaMedia)
              .comPeso(FontWeight.w600),
        ),
        const SizedBox(height: 9),
        switch (controlador.origens) {
          Ocioso() || Carregando() => const _LinhaDeEspera(),
          ComErro() => _PontoFixo(controlador: controlador),
          Pronto(:final dados) when dados.isEmpty => const Aviso(
              icone: Icons.inbox_outlined,
              texto: 'Nenhum bairro tem preço recente na base agora.',
            ),
          Pronto(:final dados) => _Lista(
              origens: dados,
              controlador: controlador,
            ),
        },
      ],
    );
  }
}

class _LinhaDeEspera extends StatelessWidget {
  const _LinhaDeEspera();

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        const SizedBox(
          width: 16,
          height: 16,
          child: CircularProgressIndicator(strokeWidth: 2),
        ),
        const SizedBox(width: 10),
        Text(
          'Carregando bairros...',
          style: Theme.of(context).textTheme.bodySmall,
        ),
      ],
    );
  }
}

/// Ultimo recurso: a lista nao carregou e a geolocalizacao pode estar
/// bloqueada. Sem isto o app ficaria sem nenhuma origem possivel, e sem origem
/// a distancia sai do calculo e o ranking vira so preco.
class _PontoFixo extends StatelessWidget {
  const _PontoFixo({required this.controlador});

  final ControladorDeRecomendacao controlador;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        BotaoSecundario(
          rotulo: 'Usar o centro da área coletada',
          aoTocar: controlador.localizando
              ? null
              : controlador.usarOrigemDeReferencia,
        ),
        const SizedBox(height: 8),
        Text(
          'Não foi possível carregar a lista de bairros. Este ponto de '
          'referência fica no meio da área coletada — não é a sua posição.',
          style: Theme.of(context).textTheme.bodySmall,
        ),
      ],
    );
  }
}

class _Lista extends StatelessWidget {
  const _Lista({required this.origens, required this.controlador});

  final List<OrigemSugerida> origens;
  final ControladorDeRecomendacao controlador;

  /// A escolhida, ou nulo quando a origem veio do aparelho, de um ponto fixo,
  /// ou quando ainda nao ha origem. Comparar por bairro em vez de guardar o
  /// objeto evita que o seletor perca a selecao se a lista for recarregada.
  OrigemSugerida? get _selecionada {
    final bairro = controlador.bairroDaOrigem;
    if (bairro == null) return null;
    for (final origem in origens) {
      if (origem.bairro == bairro) return origem;
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final estilos = Theme.of(context).textTheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          height: alturaDeToque,
          padding: const EdgeInsets.symmetric(horizontal: 14),
          decoration: BoxDecoration(
            color: Cores.superficie,
            border: Border.all(color: Cores.borda),
            borderRadius: BorderRadius.circular(12),
          ),
          child: DropdownButton<OrigemSugerida>(
            value: _selecionada,
            isExpanded: true,
            underline: const SizedBox.shrink(),
            icon: const Icon(Icons.expand_more, color: Cores.tintaSuave),
            hint: Text('Selecione o bairro', style: estilos.bodyMedium),
            items: [
              for (final origem in origens)
                DropdownMenuItem(
                  value: origem,
                  child: Text(
                    '${origem.rotulo} · ${origem.detalhe}',
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
            ],
            onChanged: controlador.localizando
                ? null
                : (origem) {
                    if (origem != null) controlador.escolherOrigem(origem);
                  },
          ),
        ),
        const SizedBox(height: 9),
        Text(
          'O ponto de partida fica no centro dos mercados do bairro, não no '
          'centro do bairro. É uma origem aproximada — serve para ordenar, '
          'não para medir o seu trajeto.',
          style: estilos.bodySmall,
        ),
      ],
    );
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
          style: estilos.bodySmall
              ?.copyWith(color: Cores.tintaMedia)
              .comPeso(FontWeight.w600),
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
