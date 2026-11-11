import 'package:flutter/material.dart';

import '../../app/escopo_do_app.dart';
import '../../core/texto.dart';
import '../../dominio/entidades/lista_de_compras.dart';
import '../../dominio/entidades/recomendacao.dart';
import '../../dominio/entidades/texto_de_classe.dart';
import '../formato/formatos.dart';
import '../tema/cores.dart';
import '../tema/tema_mercador.dart';
import '../widgets/avisos.dart';
import '../widgets/cartao.dart';

/// Detalhe de um mercado do ranking.
///
/// A tela mostra o que a API devolve hoje: total, distancia, completude, o
/// que falta e quanto cada criterio contribuiu para a nota. O detalhamento
/// preco a preco da cesta exige que o servidor devolva os itens avaliados —
/// enquanto nao devolve, esta tela nao inventa a tabela.
class TelaDoMercado extends StatelessWidget {
  const TelaDoMercado({required this.mercado, super.key});

  final MercadoRecomendado mercado;

  @override
  Widget build(BuildContext context) {
    final escopo = EscopoDoApp.de(context);
    final estilos = Theme.of(context).textTheme;
    final totalDeItens = escopo.recomendacao.itensConsultados;

    return Scaffold(
      appBar: AppBar(title: const Text('Detalhe')),
      body: SafeArea(
        top: false,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 4, 20, 28),
          children: [
            Text(mercado.nome, style: estilos.headlineSmall),
            const SizedBox(height: 6),
            Text(_ondeFica(mercado), style: estilos.bodySmall),
            const SizedBox(height: 16),
            _Total(mercado: mercado, totalDeItens: totalDeItens),
            if (mercado.itens.isNotEmpty) ...[
              const SizedBox(height: 16),
              _Cesta(mercado: mercado, lista: escopo.lista.lista),
            ],
            const SizedBox(height: 16),
            _PorQueEstaPosicao(mercado: mercado),
            // So quando a conta item a item nao veio: ela ja marca o que falta
            // em cada linha, e manter os dois seria dizer a mesma coisa duas
            // vezes em telas diferentes.
            if (mercado.itens.isEmpty && !mercado.cestaCompleta) ...[
              const SizedBox(height: 16),
              _Faltantes(mercado: mercado, lista: escopo.lista.lista),
            ],
            const SizedBox(height: 16),
            const Aviso(
              icone: Icons.receipt_long_outlined,
              texto: 'Preços observados em notas fiscais eletrônicas '
                  'publicadas no portal Preço da Hora. O valor no caixa pode '
                  'ser outro.',
            ),
          ],
        ),
      ),
    );
  }

  /// "Boca do Rio · 1,4 km em linha reta". Sem bairro, so a distancia.
  ///
  /// O bairro chega da fonte em CAIXA ALTA, como tudo nela.
  static String _ondeFica(MercadoRecomendado mercado) {
    final distancia =
        '${Formatos.distancia(mercado.distanciaKm)} em linha reta';
    final bairro = mercado.bairro;
    if (bairro == null || bairro.trim().isEmpty) return distancia;
    return '${emCaixaDeNome(bairro)} · $distancia';
  }
}

/// A conta item a item: de onde veio o total.
///
/// Substitui o cartao "Nao encontrado aqui" quando o servidor manda os itens.
/// Aquele cartao dizia o que faltava; este diz o que faltava E quanto cada
/// coisa custou — e marca o faltante na propria linha, onde a pessoa esta
/// olhando o preco.
class _Cesta extends StatelessWidget {
  const _Cesta({required this.mercado, required this.lista});

  final MercadoRecomendado mercado;
  final ListaDeCompras lista;

  @override
  Widget build(BuildContext context) {
    final estilos = Theme.of(context).textTheme;
    final temImputado = mercado.itens.any((i) => i.imputado);
    final temSemReferencia = mercado.itens.any((i) => i.semReferencia);

    return Cartao(
      filho: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('A conta', style: estilos.titleMedium),
          const SizedBox(height: 10),
          for (final item in mercado.itens)
            _LinhaDaCesta(
              item: item,
              // O servidor manda o rotulo desde a V2. A lista do usuario e
              // so a reserva, e ela falha justamente para item removido da
              // lista depois da consulta.
              nome: item.rotulo ?? lista.rotuloDe(item.idParaLista),
            ),
          const Divider(height: 18),
          Row(
            children: [
              Expanded(
                child: Text(
                  'Total',
                  style: estilos.titleMedium,
                ),
              ),
              Text(
                Formatos.moeda(mercado.custoCestaEstimado),
                style: TemaMercador.numero(tamanho: 16),
              ),
            ],
          ),
          if (temImputado || temSemReferencia) ...[
            const SizedBox(height: 10),
            Text(
              [
                if (temImputado)
                  'O que este mercado não vende entra pelo preço mediano da '
                      'região, para o total poder ser comparado com o dos '
                      'outros.',
                if (temSemReferencia)
                  'O que não tem preço em lugar nenhum fica fora da conta e '
                      'fora da completude.',
              ].join(' '),
              style: estilos.bodySmall,
            ),
          ],
        ],
      ),
    );
  }
}

class _LinhaDaCesta extends StatelessWidget {
  const _LinhaDaCesta({required this.item, required this.nome});

  final ItemDaCesta item;
  final String? nome;

  /// A segunda linha. Mostra a multiplicacao quando a quantidade e maior que
  /// um — e o que deixa a conta conferivel no olho, ja que o servidor garante
  /// que preco x quantidade fecha com o subtotal exatamente.
  /// A marca contada NESTE mercado, quando o servidor a informou.
  ///
  /// Mostra-la nao e enfeite (ADR-013 4.2): numa classe com varias marcas, o
  /// mesmo item da lista pode ser Betania aqui e Itambe no mercado de baixo, e
  /// o censo de 10/11 mostra que a troca e a regra — outra marca e mais barata
  /// que a Melitta em 27 de 48 lojas. Somar isso e mostrar so o total
  /// esconderia do usuario uma substituicao que ele talvez nao aceite.
  ///
  /// Nula quando imputado, e ai nao ha marca a dizer: nenhuma marca aceita
  /// estava neste mercado.
  String? get _marca {
    final marca = item.marcaEscolhida;
    if (marca == null || marca.isEmpty || !item.vendidoAqui) return null;
    return rotuloDeMarca(marca);
  }

  String? get _detalhe {
    if (item.semReferencia) return 'sem preço na base — fora da conta';

    final preco = Formatos.moeda(item.precoUnitario ?? 0);
    final multiplicacao =
        item.quantidade > 1 ? '${item.quantidade} × $preco' : null;

    if (item.imputado) {
      return multiplicacao == null
          ? 'estimado — não vendido aqui'
          : '$multiplicacao estimado — não vendido aqui';
    }

    final marca = _marca;
    if (marca == null) return multiplicacao;
    return multiplicacao == null ? marca : '$marca · $multiplicacao';
  }

  @override
  Widget build(BuildContext context) {
    final estilos = Theme.of(context).textTheme;
    final detalhe = _detalhe;
    final realcado = item.imputado || item.semReferencia;

    return Padding(
      padding: const EdgeInsets.only(bottom: 9),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // A API devolve so o GTIN; o nome vem da lista do usuario.
                Text(nome ?? item.rotuloOuId, style: estilos.bodyMedium),
                if (detalhe != null) ...[
                  const SizedBox(height: 2),
                  Text(
                    detalhe,
                    style: estilos.bodySmall?.copyWith(
                      color: item.imputado ? Cores.terracota : null,
                    ),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(width: 12),
          Text(
            item.subtotal == null ? '—' : Formatos.moeda(item.subtotal!),
            style: TemaMercador.numero(
              tamanho: 14,
              peso: realcado ? FontWeight.w600 : FontWeight.w700,
              cor: item.semReferencia ? Cores.tintaSuave : Cores.tinta,
            ),
          ),
        ],
      ),
    );
  }
}

class _Total extends StatelessWidget {
  const _Total({required this.mercado, required this.totalDeItens});

  final MercadoRecomendado mercado;
  final int totalDeItens;

  @override
  Widget build(BuildContext context) {
    final completa = mercado.cestaCompleta;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: completa ? Cores.verde : Cores.terracota,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            completa
                ? 'CESTA COMPLETA · ${Formatos.completude(mercado.completude, totalDeItens)}'
                : 'CESTA PARCIAL · ${Formatos.completude(mercado.completude, totalDeItens)}',
            style: const TextStyle(
              color: Colors.white,
              fontSize: 11,
              letterSpacing: 1.3,
            ).comPeso(FontWeight.w700),
          ),
          const SizedBox(height: 4),
          Text(
            Formatos.moeda(mercado.custoCestaEstimado),
            style: TemaMercador.numero(tamanho: 34, cor: Colors.white),
          ),
          if (!completa) ...[
            const SizedBox(height: 3),
            const Text(
              'soma só o que este mercado vende',
              style: TextStyle(color: Colors.white, fontSize: 13),
            ),
          ],
        ],
      ),
    );
  }
}

/// Decomposicao da nota por criterio.
///
/// E a resposta para "por que este e nao aquele". Sem ela, a nota e um numero
/// que o usuario aceita ou nao — e um trabalho sobre decisao multicriterio
/// que esconde a decisao nao mostra o que promete.
///
/// Atencao ao sinal: as contribuicoes sao de CUSTO. Barra maior e criterio
/// que tirou mais nota, nao ponto forte. Exibir isso como qualidade seria
/// inverter a leitura do modelo inteiro.
class _PorQueEstaPosicao extends StatelessWidget {
  const _PorQueEstaPosicao({required this.mercado});

  final MercadoRecomendado mercado;

  @override
  Widget build(BuildContext context) {
    final estilos = Theme.of(context).textTheme;
    final contribuicoes = mercado.contribuicoes;
    final maior = contribuicoes.values.fold<double>(
      0,
      (maximo, valor) => valor > maximo ? valor : maximo,
    );

    return Cartao(
      filho: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Nota ${Formatos.nota(mercado.nota)} de 100',
            style: estilos.titleMedium,
          ),
          const SizedBox(height: 3),
          Text(
            'O que mais pesou contra: '
            '${mercado.criterioQueMaisPesou.rotulo.toLowerCase()}',
            style: estilos.bodySmall,
          ),
          const SizedBox(height: 14),
          for (final criterio in Criterio.values)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: _LinhaDeCriterio(
                criterio: criterio,
                valor: contribuicoes[criterio] ?? 0,
                // A barra e relativa a maior contribuicao, nao a 1: com
                // valores de 0,05 a 0,30 numa escala ate 1, todas ficariam
                // rentes ao chao e a comparacao sumiria.
                proporcao: maior <= 0 ? 0 : (contribuicoes[criterio] ?? 0) / maior,
              ),
            ),
          Text(
            'Cada barra é o quanto o critério tirou da nota. Menor é melhor.',
            style: estilos.bodySmall,
          ),
        ],
      ),
    );
  }
}

class _LinhaDeCriterio extends StatelessWidget {
  const _LinhaDeCriterio({
    required this.criterio,
    required this.valor,
    required this.proporcao,
  });

  final Criterio criterio;
  final double valor;
  final double proporcao;

  @override
  Widget build(BuildContext context) {
    final estilos = Theme.of(context).textTheme;
    return Row(
      children: [
        SizedBox(
          width: 86,
          child: Text(criterio.rotulo, style: estilos.bodySmall),
        ),
        Expanded(
          child: ClipRRect(
            borderRadius: BorderRadius.circular(999),
            child: LinearProgressIndicator(
              value: proporcao.clamp(0.0, 1.0),
              minHeight: 8,
              backgroundColor: Cores.trilha,
              valueColor: const AlwaysStoppedAnimation<Color>(Cores.verdeMedio),
            ),
          ),
        ),
        const SizedBox(width: 10),
        SizedBox(
          width: 42,
          child: Text(
            Formatos.contribuicao(valor),
            textAlign: TextAlign.right,
            style: TemaMercador.numero(
              tamanho: 13,
              peso: FontWeight.w600,
              cor: Cores.tintaMedia,
            ),
          ),
        ),
      ],
    );
  }
}

class _Faltantes extends StatelessWidget {
  const _Faltantes({required this.mercado, required this.lista});

  final MercadoRecomendado mercado;
  final ListaDeCompras lista;

  @override
  Widget build(BuildContext context) {
    final estilos = Theme.of(context).textTheme;

    return Cartao(
      fundo: Cores.superficieTenue,
      filho: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Não encontrado aqui',
            style: estilos.titleMedium?.copyWith(color: Cores.terracota),
          ),
          const SizedBox(height: 9),
          for (final gtin in mercado.itensFaltantes)
            Padding(
              padding: const EdgeInsets.only(bottom: 5),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Padding(
                    padding: EdgeInsets.only(top: 3),
                    child: Icon(Icons.remove, size: 14, color: Cores.terracota),
                  ),
                  const SizedBox(width: 7),
                  Expanded(
                    // A API devolve so o GTIN; o nome vem da lista do
                    // usuario. Se o produto foi tirado da lista depois da
                    // consulta, o codigo e o que sobra de honesto para exibir.
                    child: Text(
                      lista.rotuloDe('$gtin') ?? 'GTIN $gtin',
                      style: estilos.bodyMedium,
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}
