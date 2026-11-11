import 'package:flutter/material.dart';

import '../../app/escopo_do_app.dart';
import '../../dominio/casos_de_uso/buscar_no_catalogo.dart';
import '../../dominio/entidades/classe_de_produto.dart';
import '../../dominio/entidades/produto.dart';
import '../estado/controlador_da_lista.dart';
import '../estado/controlador_de_busca.dart';
import '../estado/estado_de_carga.dart';
import '../tema/cores.dart';
import '../tema/tema_mercador.dart';
import '../widgets/avisos.dart';
import '../widgets/cartao.dart';

class TelaDeBusca extends StatefulWidget {
  const TelaDeBusca({super.key});

  @override
  State<TelaDeBusca> createState() => _TelaDeBuscaState();
}

class _TelaDeBuscaState extends State<TelaDeBusca> {
  final TextEditingController _campo = TextEditingController();
  ControladorDeBusca? _busca;

  /// O controlador precisa de uma dependencia que vem da arvore, e por isso
  /// nasce aqui e nao em initState. A guarda de nulo garante que ele seja
  /// criado uma vez so, mesmo que as dependencias mudem.
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _busca ??= ControladorDeBusca(
      EscopoDoApp.de(context).dependencias.buscarNoCatalogo,
    );
  }

  @override
  void dispose() {
    _campo.dispose();
    _busca?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final busca = _busca!;
    final lista = EscopoDoApp.de(context).lista;

    return Scaffold(
      appBar: AppBar(title: const Text('Buscar produto')),
      body: SafeArea(
        top: false,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 4, 20, 10),
              child: TextField(
                controller: _campo,
                autofocus: true,
                textInputAction: TextInputAction.search,
                onChanged: busca.digitou,
                onSubmitted: (_) => busca.buscarAgora(),
                decoration: InputDecoration(
                  hintText: 'leite, feijão, café...',
                  prefixIcon: const Icon(Icons.search, size: 19),
                  filled: true,
                  fillColor: Cores.superficie,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: const BorderSide(color: Cores.borda),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: const BorderSide(color: Cores.borda),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: const BorderSide(color: Cores.verde, width: 1.5),
                  ),
                ),
              ),
            ),
            Expanded(
              child: ListenableBuilder(
                listenable: busca,
                builder: (context, _) => _Resultado(
                  estado: busca.estado,
                  lista: lista,
                  aoRepetir: busca.buscarAgora,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Resultado extends StatelessWidget {
  const _Resultado({
    required this.estado,
    required this.lista,
    required this.aoRepetir,
  });

  final EstadoDeCarga<ResultadoDaBusca> estado;
  final ControladorDaLista lista;
  final VoidCallback aoRepetir;

  @override
  Widget build(BuildContext context) {
    // O switch exaustivo e a razao de EstadoDeCarga ser selado: um estado
    // novo quebraria a compilacao aqui, em vez de cair num `else` silencioso.
    return switch (estado) {
      Ocioso<ResultadoDaBusca>() => const _Instrucao(),
      Carregando<ResultadoDaBusca>() =>
        const Center(child: CircularProgressIndicator()),
      ComErro<ResultadoDaBusca>(:final erro) => Padding(
          padding: const EdgeInsets.all(32),
          child: PainelDeErro(erro: erro, aoRepetir: aoRepetir),
        ),
      Pronto<ResultadoDaBusca>(:final dados) when dados.estaVazio =>
        const _NadaEncontrado(),
      Pronto<ResultadoDaBusca>(:final dados) => ListenableBuilder(
          listenable: lista,
          builder: (context, _) => _Secoes(dados: dados, lista: lista),
        ),
    };
  }
}

/// Classes primeiro, produtos sem classe depois — e com os titulos visiveis.
///
/// A especificacao (classe-de-produto.md 8) pedia que "os resultados passem a
/// ser classes" e que o SKU unico virasse "uma escolha dentro da classe, nao um
/// resultado separado". A primeira metade esta cumprida: o produto que e membro
/// de uma classe devolvida NAO aparece solto (`BuscarNoCatalogo`). A segunda
/// nao pode ser: cinco GTINs do catalogo nao estao em classe nenhuma — sao
/// exclusoes de curadoria por apresentacao, patamar de preco ou falta de ganho
/// de cobertura —, e um GTIN fora de classe nao tem classe de onde ser
/// escolhido. Devolver so classes os tornaria inalcancaveis no app, e a
/// exclusao foi decisao sobre SUBSTITUIBILIDADE, nao sobre o produto existir.
///
/// Os titulos existem porque a diferenca entre as duas secoes muda o
/// resultado da consulta, e nao e adivinhavel: um item de classe aceita
/// substituicao de marca e um avulso nao.
class _Secoes extends StatelessWidget {
  const _Secoes({required this.dados, required this.lista});

  final ResultadoDaBusca dados;
  final ControladorDaLista lista;

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 6, 20, 24),
      children: [
        if (dados.classes.isNotEmpty) ...[
          const _Titulo(
            texto: 'Classes de produto',
            explicacao: 'Aceitam troca de marca: o Mercador conta a mais '
                'barata disponível em cada mercado.',
          ),
          for (final classe in dados.classes) ...[
            _CartaoDeClasse(
              classe: classe,
              jaNaLista: lista.contemClasse(classe.slug),
              aoAdicionar: () => _adicionarClasse(context, classe),
            ),
            const SizedBox(height: 10),
          ],
        ],
        if (dados.avulsos.isNotEmpty) ...[
          if (dados.classes.isNotEmpty) const SizedBox(height: 10),
          const _Titulo(
            texto: 'Produtos avulsos',
            explicacao: 'Fora de qualquer classe, por apresentação ou faixa '
                'de preço. Entram na lista sem troca de marca.',
          ),
          for (final produto in dados.avulsos) ...[
            _CartaoDeProduto(
              produto: produto,
              jaNaLista: lista.contemGtin(produto.gtin),
              aoAdicionar: () => _adicionarProduto(context, produto),
            ),
            const SizedBox(height: 10),
          ],
        ],
      ],
    );
  }

  void _adicionarClasse(BuildContext context, ClasseDeProduto classe) {
    // Todas as marcas aceitas, que e o padrao da ADR-013 2.1: quem se importa
    // com a marca do cafe abre o item depois e restringe o cafe.
    lista.adicionarClasse(classe);
    _avisar(context, '${classe.rotulo} entrou na lista');
  }

  void _adicionarProduto(BuildContext context, Produto produto) {
    lista.adicionar(produto);
    _avisar(context, '${produto.rotulo} entrou na lista');
  }

  void _avisar(BuildContext context, String texto) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(content: Text(texto), duration: const Duration(seconds: 2)),
      );
  }
}

class _Titulo extends StatelessWidget {
  const _Titulo({required this.texto, required this.explicacao});

  final String texto;
  final String explicacao;

  @override
  Widget build(BuildContext context) {
    final estilos = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.fromLTRB(2, 4, 2, 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            texto.toUpperCase(),
            style: estilos.labelSmall
                ?.copyWith(color: Cores.verde, letterSpacing: 1.2)
                .comPeso(FontWeight.w700),
          ),
          const SizedBox(height: 3),
          Text(
            explicacao,
            style: estilos.bodySmall
                ?.copyWith(color: Cores.tintaSuave, fontSize: 12),
          ),
        ],
      ),
    );
  }
}

class _CartaoDeClasse extends StatelessWidget {
  const _CartaoDeClasse({
    required this.classe,
    required this.jaNaLista,
    required this.aoAdicionar,
  });

  final ClasseDeProduto classe;
  final bool jaNaLista;
  final VoidCallback aoAdicionar;

  @override
  Widget build(BuildContext context) {
    final estilos = Theme.of(context).textTheme;
    return Cartao(
      preenchimento: const EdgeInsets.fromLTRB(16, 12, 8, 12),
      filho: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(classe.rotulo, style: estilos.titleMedium),
                const SizedBox(height: 3),
                Text(
                  '${classe.resumoDeMarcas} · '
                  '${classe.descricaoDasMarcas(classe.todosOsGtins)}',
                  style: estilos.bodySmall,
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          IconButton(
            onPressed: aoAdicionar,
            icon: Icon(jaNaLista ? Icons.done : Icons.add),
            color: jaNaLista ? Cores.verdeMedio : Cores.verde,
            tooltip: jaNaLista
                ? 'Somar mais um ${classe.rotulo}'
                : 'Adicionar ${classe.rotulo}',
            constraints: const BoxConstraints.tightFor(width: 48, height: 48),
          ),
        ],
      ),
    );
  }
}

class _CartaoDeProduto extends StatelessWidget {
  const _CartaoDeProduto({
    required this.produto,
    required this.jaNaLista,
    required this.aoAdicionar,
  });

  final Produto produto;
  final bool jaNaLista;
  final VoidCallback aoAdicionar;

  @override
  Widget build(BuildContext context) {
    final estilos = Theme.of(context).textTheme;
    return Cartao(
      preenchimento: const EdgeInsets.fromLTRB(16, 12, 8, 12),
      filho: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(produto.rotulo, style: estilos.titleMedium),
                if (produto.detalhe.isNotEmpty) ...[
                  const SizedBox(height: 3),
                  Text(produto.detalhe, style: estilos.bodySmall),
                ],
              ],
            ),
          ),
          const SizedBox(width: 8),
          IconButton(
            onPressed: aoAdicionar,
            icon: Icon(jaNaLista ? Icons.done : Icons.add),
            color: jaNaLista ? Cores.verdeMedio : Cores.verde,
            tooltip: jaNaLista
                ? 'Somar mais um ${produto.rotulo}'
                : 'Adicionar ${produto.rotulo}',
            constraints: const BoxConstraints.tightFor(width: 48, height: 48),
          ),
        ],
      ),
    );
  }
}

class _Instrucao extends StatelessWidget {
  const _Instrucao();

  @override
  Widget build(BuildContext context) => const Padding(
        padding: EdgeInsets.fromLTRB(20, 8, 20, 20),
        child: Aviso(
          icone: Icons.info_outline,
          texto: 'Digite ao menos duas letras. A busca compara trigramas, '
              'então "leit" já encontra "Leite UHT integral".',
        ),
      );
}

class _NadaEncontrado extends StatelessWidget {
  const _NadaEncontrado();

  @override
  Widget build(BuildContext context) => const Padding(
        padding: EdgeInsets.fromLTRB(20, 8, 20, 20),
        child: Aviso(
          icone: Icons.help_outline,
          titulo: 'Nenhum produto com esse nome',
          texto: 'O catálogo só tem os produtos já coletados. A varredura '
              'ampla depende de autorização da SEFAZ-BA e está desligada.',
        ),
      );
}
