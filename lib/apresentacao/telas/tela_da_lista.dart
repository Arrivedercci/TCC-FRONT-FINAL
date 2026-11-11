import 'package:flutter/material.dart';

import '../../app/escopo_do_app.dart';
import '../../app/rotas.dart';
import '../../dominio/entidades/chave_da_lista.dart';
import '../../dominio/entidades/lista_de_compras.dart';
import '../../dominio/entidades/prioridades.dart';
import '../estado/controlador_da_lista.dart';
import '../estado/estado_de_carga.dart';
import '../tema/cores.dart';
import '../tema/tema_mercador.dart';
import '../widgets/botoes.dart';
import '../widgets/folha_de_marcas.dart';
import '../widgets/seletor_de_quantidade.dart';

/// Tela inicial: montar a cesta.
class TelaDaLista extends StatelessWidget {
  const TelaDaLista({super.key});

  @override
  Widget build(BuildContext context) {
    final lista = EscopoDoApp.de(context).lista;

    return Scaffold(
      body: SafeArea(
        child: ListenableBuilder(
          listenable: lista,
          builder: (context, _) => _Conteudo(lista: lista),
        ),
      ),
    );
  }
}

class _Conteudo extends StatelessWidget {
  const _Conteudo({required this.lista});

  final ControladorDaLista lista;

  @override
  Widget build(BuildContext context) {
    final estilos = Theme.of(context).textTheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'MERCADOR',
                style: estilos.labelSmall
                    ?.copyWith(color: Cores.verde, letterSpacing: 1.6)
                    .comPeso(FontWeight.w700),
              ),
              const SizedBox(height: 4),
              Text('Minha lista', style: estilos.displaySmall),
              const SizedBox(height: 5),
              Text(
                lista.estaVazia ? 'Nenhum produto ainda' : _resumo(lista),
                style: estilos.bodySmall,
              ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
          child: _CampoDeAtalho(aoTocar: () => Rotas.abrirBusca(context)),
        ),
        const Padding(
          padding: EdgeInsets.fromLTRB(14, 0, 14, 10),
          child: _FaixaDePrioridades(),
        ),
        Expanded(
          child: lista.estaVazia
              ? const _ListaVazia()
              : _ItensDaLista(lista: lista),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
          child: BotaoPrimario(
            rotulo: 'Ver mercados',
            // Desabilitado em vez de escondido: o botao sumir e reaparecer
            // faz o rodape pular a cada item adicionado.
            aoTocar: lista.estaVazia
                ? null
                : () => Rotas.abrirLocalizacao(context),
          ),
        ),
      ],
    );
  }
}

class _CampoDeAtalho extends StatelessWidget {
  const _CampoDeAtalho({required this.aoTocar});

  final VoidCallback aoTocar;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Cores.superficie,
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        onTap: aoTocar,
        borderRadius: BorderRadius.circular(12),
        child: Container(
          height: 48,
          padding: const EdgeInsets.symmetric(horizontal: 14),
          decoration: BoxDecoration(
            border: Border.all(color: Cores.borda),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Row(
            children: [
              const Icon(Icons.search, size: 19, color: Cores.tintaSuave),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  'Buscar produto',
                  style: Theme.of(context)
                      .textTheme
                      .bodyMedium
                      ?.copyWith(color: Cores.tintaSuave, fontSize: 15),
                ),
              ),
              // A seta e o que separa isto de um campo de texto. Sem ela o
              // controle e identico a uma caixa de digitacao, e quem toca
              // espera teclado em vez de outra tela.
              const Icon(
                Icons.chevron_right,
                size: 20,
                color: Cores.tintaSuave,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Que prioridades o ranking vai usar, e o caminho para mexer nelas.
///
/// Deliberadamente discreta: a acao principal desta tela e montar a lista e ver
/// o ranking, e a entrada e para quem ja conhece o app. Quem esta comecando
/// continua recebendo a oferta de elicitacao DEPOIS do primeiro ranking, que e
/// o unico momento em que a pessoa ja viu o que pesos fazem.
///
/// Ainda assim a linha de estado fica sempre visivel, mesmo com a lista vazia:
/// de quem sao os pesos e o que explica o ranking, e descobrir isso so depois
/// de consultar seria descobrir tarde.
class _FaixaDePrioridades extends StatelessWidget {
  const _FaixaDePrioridades();

  @override
  Widget build(BuildContext context) {
    final prioridades = EscopoDoApp.de(context).prioridades;

    return ListenableBuilder(
      listenable: prioridades,
      builder: (context, _) {
        // Enquanto a leitura do aparelho nao voltou nao ha o que dizer. Entre
        // "padrao" e "suas", mostrar um e trocar pelo outro num piscar e pior
        // do que o espaco reservado por alguns milissegundos — e reservar a
        // altura evita a tela pular quando o texto chega.
        if (prioridades.estado is Carregando<Prioridades>) {
          return const SizedBox(height: 44);
        }

        final estilos = Theme.of(context).textTheme;
        final proprias = prioridades.personalizadas;

        return Semantics(
          button: true,
          child: InkWell(
            onTap: () => Rotas.abrirPrioridades(context),
            borderRadius: BorderRadius.circular(10),
            child: Container(
              constraints: const BoxConstraints(minHeight: 44),
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 5),
              child: Row(
                children: [
                  Icon(
                    Icons.tune,
                    size: 16,
                    color: proprias ? Cores.verde : Cores.tintaSuave,
                  ),
                  const SizedBox(width: 9),
                  Expanded(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          proprias
                              ? 'Usando suas prioridades'
                              : 'Usando as prioridades padrão',
                          style: estilos.bodySmall
                              ?.copyWith(color: Cores.tintaMedia, fontSize: 13)
                              .comPeso(FontWeight.w600),
                        ),
                        Text(
                          _detalhe(proprias, prioridades.guardadas),
                          style: estilos.bodySmall?.copyWith(
                            color: Cores.tintaSuave,
                            fontSize: 11.5,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const Icon(
                    Icons.chevron_right,
                    size: 18,
                    color: Cores.tintaSuave,
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  /// O padrao nao mostra numeros de propósito: o vetor da elicitacao de
  /// referencia so chega ao app junto com uma recomendacao, e nao existe
  /// endpoint que o devolva antes. Inventar os numeros aqui seria manter uma
  /// copia livre para divergir da do servidor.
  static String _detalhe(bool proprias, bool guardadas) {
    if (!proprias) return 'elicitadas com o autor do trabalho';
    return guardadas
        ? 'salvas só neste aparelho'
        : 'válidas só nesta sessão: o aparelho recusou salvar';
  }
}

class _ListaVazia extends StatelessWidget {
  const _ListaVazia();

  @override
  Widget build(BuildContext context) {
    final estilos = Theme.of(context).textTheme;
    // Acima do centro geometrico: centralizado de verdade, o bloco cai perto
    // do rodape e deixa um vao grande logo abaixo do campo de busca, que e
    // para onde o olho vai depois do titulo.
    return Align(
      alignment: const Alignment(0, -0.45),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 40),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.shopping_basket_outlined,
              size: 34,
              color: Cores.tintaSuave,
            ),
            const SizedBox(height: 14),
            Text(
              'Monte sua lista e o Mercador diz onde ela sai melhor.',
              textAlign: TextAlign.center,
              style: estilos.bodyMedium?.copyWith(color: Cores.tintaSuave),
            ),
          ],
        ),
      ),
    );
  }
}

/// "2 produtos · 3 itens" — os dois numeros so coincidem quando ninguem pediu
/// duas unidades do mesmo produto, e e ai que o numero sozinho mente.
///
/// Funcao de biblioteca e nao metodo estatico de um dos widgets: quem a chama
/// e `_Conteudo`, e pendura-la noutra classe obrigaria a qualificar a chamada
/// sem ganhar nada.
String _resumo(ControladorDaLista lista) {
  final produtos = lista.quantidadeDeProdutos;
  final unidades = lista.itens.fold<int>(0, (soma, i) => soma + i.quantidade);
  final parteProdutos = produtos == 1 ? '1 produto' : '$produtos produtos';
  if (unidades == produtos) return parteProdutos;
  return '$parteProdutos · $unidades itens';
}

class _ItensDaLista extends StatelessWidget {
  const _ItensDaLista({required this.lista});

  final ControladorDaLista lista;

  @override
  Widget build(BuildContext context) {
    final itens = lista.itens;
    // `Align` no topo mais `shrinkWrap` dao ao cartao a altura dos itens em vez
    // de estica-lo ate o rodape: com dois itens, a moldura branca ocupava meia
    // tela vazia. A lista continua rolando quando passa da altura disponivel, e
    // o custo de medir tudo e irrelevante numa lista de compras.
    return Align(
      alignment: Alignment.topCenter,
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 20),
        decoration: BoxDecoration(
          color: Cores.superficie,
          border: Border.all(color: Cores.borda),
          borderRadius: BorderRadius.circular(16),
        ),
        clipBehavior: Clip.antiAlias,
        child: ListView.separated(
          shrinkWrap: true,
          padding: EdgeInsets.zero,
          itemCount: itens.length,
          separatorBuilder: (_, __) => const Divider(),
          itemBuilder: (context, indice) => _Linha(
            item: itens[indice],
            lista: lista,
          ),
        ),
      ),
    );
  }
}

class _Linha extends StatelessWidget {
  const _Linha({required this.item, required this.lista});

  final ItemDaLista item;
  final ControladorDaLista lista;

  @override
  Widget build(BuildContext context) {
    final estilos = Theme.of(context).textTheme;
    // A CHAVE, e nao o produto: `item.produto` e nulo em modo classe, porque
    // ali nao existe um produto — existe um conjunto de marcas aceitas, e qual
    // delas sera comprada e resposta do servidor, por mercado.
    final chave = item.chave;
    final deClasse = chave is ItemPorClasse && chave.aceitaEscolhaDeMarca;

    final texto = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          chave.rotulo,
          style: estilos.titleMedium,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
        ),
        if (chave.detalhe.isNotEmpty) ...[
          const SizedBox(height: 2),
          Row(
            children: [
              Flexible(
                child: Text(
                  chave.detalhe,
                  style: estilos.bodySmall,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              // A seta e o que diz que o detalhe e tocavel. Sem ela, "3 marcas"
              // parece informacao e nao controle, e ninguem descobre que pode
              // restringir — que e a mitigacao da ressalva da ADR-013 10.
              if (deClasse) ...[
                const SizedBox(width: 3),
                const Icon(
                  Icons.expand_more,
                  size: 15,
                  color: Cores.tintaSuave,
                ),
              ],
            ],
          ),
        ],
      ],
    );

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 10, 8),
      child: Row(
        children: [
          Expanded(
            child: deClasse
                ? Semantics(
                    button: true,
                    label: 'Escolher marcas de ${chave.rotulo}',
                    child: InkWell(
                      onTap: () => _escolherMarcas(context, chave),
                      borderRadius: BorderRadius.circular(8),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 4),
                        child: texto,
                      ),
                    ),
                  )
                : texto,
          ),
          const SizedBox(width: 10),
          SeletorDeQuantidade(
            quantidade: item.quantidade,
            rotuloDoProduto: chave.rotulo,
            aoDiminuir: () => lista.diminuir(chave.id),
            aoAumentar: () => lista.aumentar(chave.id),
          ),
        ],
      ),
    );
  }

  Future<void> _escolherMarcas(
    BuildContext context,
    ItemPorClasse chave,
  ) async {
    final aceitos = await abrirFolhaDeMarcas(context, chave: chave);
    // Nulo e fechar sem confirmar, que nao e o mesmo que aceitar o que estava
    // marcado na hora. Conjunto vazio nao chega aqui — a folha desabilita a
    // ultima caixa —, e se chegasse `restringirMarcas` o ignoraria.
    if (aceitos == null) return;
    lista.restringirMarcas(chave.id, aceitos);
  }
}
