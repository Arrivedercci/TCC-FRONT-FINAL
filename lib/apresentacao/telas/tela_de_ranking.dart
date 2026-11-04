import 'dart:async';

import 'package:flutter/material.dart';

import '../../app/escopo_do_app.dart';
import '../../app/rotas.dart';
import '../../core/resultado.dart';
import '../../dominio/entidades/lista_de_compras.dart';
import '../../dominio/entidades/recomendacao.dart';
import '../estado/controlador_de_recomendacao.dart';
import '../estado/estado_de_carga.dart';
import '../formato/formatos.dart';
import '../tema/cores.dart';
import '../tema/tema_mercador.dart';
import '../widgets/avisos.dart';
import '../widgets/barra_de_nota.dart';
import '../widgets/cartao.dart';

class TelaDeRanking extends StatefulWidget {
  const TelaDeRanking({super.key});

  @override
  State<TelaDeRanking> createState() => _TelaDeRankingState();
}

class _TelaDeRankingState extends State<TelaDeRanking> {
  bool _consultaDisparada = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_consultaDisparada) return;
    _consultaDisparada = true;
    unawaited(_consultar());
  }

  Future<void> _consultar() {
    final escopo = EscopoDoApp.de(context);
    return escopo.recomendacao.consultar(escopo.lista.lista);
  }

  @override
  Widget build(BuildContext context) {
    final escopo = EscopoDoApp.de(context);

    return Scaffold(
      appBar: AppBar(title: const Text('Mercados')),
      body: SafeArea(
        top: false,
        child: ListenableBuilder(
          listenable: escopo.recomendacao,
          builder: (context, _) => switch (escopo.recomendacao.estado) {
            Ocioso<Recomendacao>() ||
            Carregando<Recomendacao>() =>
              const Center(child: CircularProgressIndicator()),
            ComErro<Recomendacao>(:final erro) => Padding(
                padding: const EdgeInsets.all(32),
                child: PainelDeErro(erro: erro, aoRepetir: _consultar),
              ),
            Pronto<Recomendacao>(:final dados) => _Resultado(
                recomendacao: dados,
                lista: escopo.lista.lista,
                totalDeItens: escopo.recomendacao.itensConsultados,
                raioKm: escopo.recomendacao.raioKm,
              ),
          },
        ),
      ),
    );
  }
}

class _Resultado extends StatelessWidget {
  const _Resultado({
    required this.recomendacao,
    required this.lista,
    required this.totalDeItens,
    required this.raioKm,
  });

  final Recomendacao recomendacao;
  final ListaDeCompras lista;
  final int totalDeItens;
  final double raioKm;

  @override
  Widget build(BuildContext context) {
    // Cada situacao e uma tela diferente. Tratar as tres como "lista que por
    // acaso veio vazia" faria o app dizer "nenhum mercado" quando o que houve
    // foi o piso de completude cortar todo mundo — diagnostico errado.
    return switch (recomendacao.situacao) {
      SituacaoDaRecomendacao.semMercadosNoRaio => _SemMercados(raioKm: raioKm),
      SituacaoDaRecomendacao.nenhumAtingeCompletudeMinima =>
        _CortadosPeloPiso(recomendacao: recomendacao),
      SituacaoDaRecomendacao.ok => _ListaDeMercados(
          recomendacao: recomendacao,
          lista: lista,
          totalDeItens: totalDeItens,
        ),
    };
  }
}

class _ListaDeMercados extends StatelessWidget {
  const _ListaDeMercados({
    required this.recomendacao,
    required this.lista,
    required this.totalDeItens,
  });

  final Recomendacao recomendacao;
  final ListaDeCompras lista;
  final int totalDeItens;

  @override
  Widget build(BuildContext context) {
    final estilos = Theme.of(context).textTheme;
    final completos = recomendacao.quantidadeCompleta;

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 4, 20, 28),
      children: [
        Text(
          completos > 0
              ? '$completos ${completos == 1 ? "mercado tem" : "mercados têm"} a lista inteira'
              : 'Nenhum mercado tem a lista inteira',
          style: estilos.headlineSmall,
        ),
        const SizedBox(height: 7),
        Text(
          '${recomendacao.candidatosEncontrados} no raio · '
          '${recomendacao.eliminadosPeloPiso} cortados pelo piso de completude',
          style: estilos.bodySmall,
        ),
        const SizedBox(height: 14),
        _Pesos(pesos: recomendacao.pesos, estrategia: recomendacao.estrategia),
        if (recomendacao.nenhumMercadoCompleto) ...[
          const SizedBox(height: 14),
          Aviso(
            icone: Icons.warning_amber_outlined,
            titulo: 'Nenhuma cesta completa',
            texto: 'Os totais abaixo são parciais: cada um deixa de fora o '
                'que o mercado não vende, então eles não se comparam '
                'diretamente. Tirar o item raro da lista resolve.',
          ),
        ],
        const SizedBox(height: 14),
        for (var indice = 0; indice < recomendacao.mercados.length; indice++)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: _CartaoDeMercado(
              posicao: indice + 1,
              mercado: recomendacao.mercados[indice],
              totalDeItens: totalDeItens,
              aoTocar: () =>
                  Rotas.abrirMercado(context, recomendacao.mercados[indice]),
            ),
          ),
      ],
    );
  }
}

class _Pesos extends StatelessWidget {
  const _Pesos({required this.pesos, required this.estrategia});

  final Pesos pesos;
  final String estrategia;

  @override
  Widget build(BuildContext context) {
    final estilos = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          spacing: 6,
          runSpacing: 6,
          children: [
            for (final criterio in Criterio.values)
              _Pilula(
                texto: '${criterio.rotulo} '
                    '${Formatos.porcentagem(pesos.de(criterio))}',
              ),
          ],
        ),
        const SizedBox(height: 7),
        // Mostrar os pesos e o que separa "o app decidiu" de "o modelo
        // decidiu, e assim" — e agora tambem mostra DE QUEM sao os pesos, ja
        // que eles podem ser os do servidor ou os do proprio usuario.
        Text('Agregação por $estrategia', style: estilos.bodySmall),
        const SizedBox(height: 10),
        const _AjustarPrioridades(),
      ],
    );
  }
}

/// Convite a elicitar os proprios pesos, oferecido DEPOIS do primeiro ranking.
///
/// A ordem e deliberada: cinco perguntas antes de o usuario ver qualquer
/// resultado cobram dele antes de entregar valor, e pior, pedem que ele opine
/// sobre pesos sem ter visto o que pesos fazem. Depois do ranking ele ja sabe o
/// que esta ajustando.
class _AjustarPrioridades extends StatefulWidget {
  const _AjustarPrioridades();

  @override
  State<_AjustarPrioridades> createState() => _AjustarPrioridadesState();
}

class _AjustarPrioridadesState extends State<_AjustarPrioridades> {
  Future<void> _abrir() async {
    final escopo = EscopoDoApp.de(context);
    final antes = escopo.prioridades.emUso;

    await Rotas.abrirPrioridades(context);
    if (!mounted) return;

    // Comparacao por identidade, nao por valor: nem `Prioridades` nem `Pesos`
    // definem `==`, entao identidade diferente significa exatamente "o que
    // vale agora nao e o mesmo objeto de antes" — houve elicitacao nova ou
    // volta ao padrao. Funciona nos dois sentidos porque `PrioridadesPadrao`
    // e const: padrao que continua padrao e o MESMO objeto, e nao reconsulta.
    if (!identical(escopo.prioridades.emUso, antes)) {
      await escopo.recomendacao.consultar(escopo.lista.lista);
    }
  }

  @override
  Widget build(BuildContext context) {
    final escopo = EscopoDoApp.de(context);

    // Ouve o controlador das prioridades, e nao so o de recomendacao: depois de
    // um `voltarAoPadrao` que falhou nao ha nova consulta, e sem este
    // `ListenableBuilder` o rotulo ficaria dizendo o que nao e mais verdade.
    return ListenableBuilder(
      listenable: escopo.prioridades,
      builder: (context, _) {
        final proprias = escopo.prioridades.personalizadas;

        return Row(
          children: [
            TextButton.icon(
              onPressed: () => unawaited(_abrir()),
              icon: const Icon(Icons.tune, size: 17),
              label: Text(
                proprias ? 'Revisar prioridades' : 'Ajustar ao meu caso',
              ),
              style: TextButton.styleFrom(
                foregroundColor: Cores.tintaMedia,
                padding: const EdgeInsets.symmetric(horizontal: 8),
                textStyle: const TextStyle(fontSize: 13)
                    .comPeso(FontWeight.w600),
              ),
            ),
            if (proprias)
              // Rotulo curto porque aqui ele divide a linha com o de revisar;
              // na tela de prioridades, onde o botao e sozinho, ele e
              // "Voltar as prioridades padrao" por extenso.
              TextButton(
                onPressed: () => unawaited(_voltarAoPadrao(escopo)),
                style: TextButton.styleFrom(
                  foregroundColor: Cores.tintaSuave,
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  textStyle: const TextStyle(fontSize: 13),
                ),
                child: const Text('Voltar ao padrão'),
              ),
          ],
        );
      },
    );
  }

  Future<void> _voltarAoPadrao(EscopoDoApp escopo) async {
    final resultado = await escopo.prioridades.voltarAoPadrao();
    if (!mounted) return;

    // Se nao deu para apagar, nada muda: reconsultar com o padrao mostraria um
    // ranking que a proxima abertura do app desmentiria.
    if (resultado case Falha(:final erro)) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(erro.mensagem)));
      return;
    }
    await escopo.recomendacao.consultar(escopo.lista.lista);
  }
}

class _Pilula extends StatelessWidget {
  const _Pilula({required this.texto});

  final String texto;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: Cores.superficie,
          border: Border.all(color: Cores.borda),
          borderRadius: BorderRadius.circular(999),
        ),
        child: Text(
          texto,
          style: const TextStyle(
            fontSize: 11.5,
            color: Cores.tintaMedia,
          ).comPeso(FontWeight.w600),
        ),
      );
}

class _CartaoDeMercado extends StatelessWidget {
  const _CartaoDeMercado({
    required this.posicao,
    required this.mercado,
    required this.totalDeItens,
    required this.aoTocar,
  });

  final int posicao;
  final MercadoRecomendado mercado;
  final int totalDeItens;
  final VoidCallback aoTocar;

  @override
  Widget build(BuildContext context) {
    final estilos = Theme.of(context).textTheme;
    final primeiro = posicao == 1;

    return Cartao(
      destacado: primeiro,
      aoTocar: aoTocar,
      preenchimento: const EdgeInsets.fromLTRB(16, 15, 16, 15),
      filho: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _Posicao(numero: posicao, destacada: primeiro),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  mercado.nome,
                  style: estilos.titleMedium,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              const SizedBox(width: 8),
              Text(
                Formatos.nota(mercado.nota),
                style: TemaMercador.numero(
                  tamanho: 17,
                  cor: primeiro ? Cores.verdeEscuro : Cores.tintaMedia,
                ),
              ),
            ],
          ),
          const SizedBox(height: 11),
          BarraDeNota(nota: mercado.notaNormalizada, destacada: primeiro),
          const SizedBox(height: 11),
          Wrap(
            spacing: 12,
            runSpacing: 4,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Text(
                Formatos.moeda(mercado.custoCestaEstimado),
                style: TemaMercador.numero(tamanho: 17, cor: Cores.terracota),
              ),
              Text(
                Formatos.distancia(mercado.distanciaKm),
                style: estilos.bodySmall,
              ),
              Text(
                Formatos.completude(mercado.completude, totalDeItens),
                style: estilos.bodySmall?.copyWith(
                  color: mercado.cestaCompleta
                      ? Cores.tintaSuave
                      : Cores.terracota,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _Posicao extends StatelessWidget {
  const _Posicao({required this.numero, required this.destacada});

  final int numero;
  final bool destacada;

  @override
  Widget build(BuildContext context) => Container(
        width: 24,
        height: 24,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: destacada ? Cores.verde : Cores.superficieTenue,
          borderRadius: BorderRadius.circular(8),
        ),
        child: Text(
          '$numero',
          style: TemaMercador.numero(
            tamanho: 13,
            cor: destacada ? Colors.white : Cores.tintaMedia,
          ),
        ),
      );
}

class _SemMercados extends StatelessWidget {
  const _SemMercados({required this.raioKm});

  final double raioKm;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.all(24),
        child: Center(
          child: Aviso(
            icone: Icons.location_off_outlined,
            titulo: 'Nenhum mercado no raio',
            texto: 'Não há mercado com preços coletados a '
                '${Formatos.distancia(raioKm)} daqui. A coleta manual cobriu '
                'uma região de Salvador; fora dela o banco está vazio.',
          ),
        ),
      );
}

class _CortadosPeloPiso extends StatelessWidget {
  const _CortadosPeloPiso({required this.recomendacao});

  final Recomendacao recomendacao;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.all(24),
        child: Center(
          child: Aviso(
            icone: Icons.filter_alt_off_outlined,
            titulo: 'Todos ficaram abaixo do mínimo',
            texto: '${recomendacao.candidatosEncontrados} mercados estão perto, '
                'mas nenhum cobre metade da sua lista. Comparar cestas tão '
                'incompletas daria um ranking sem sentido, então ele não é '
                'mostrado. Tire os itens mais raros e tente de novo.',
          ),
        ),
      );
}
