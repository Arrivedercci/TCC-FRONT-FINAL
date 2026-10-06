import 'package:flutter/material.dart';

import '../../app/escopo_do_app.dart';
import '../../dominio/entidades/produto.dart';
import '../estado/controlador_da_lista.dart';
import '../estado/controlador_de_busca.dart';
import '../estado/estado_de_carga.dart';
import '../tema/cores.dart';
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
    _busca ??= ControladorDeBusca(EscopoDoApp.de(context).dependencias.buscarProdutos);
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

  final EstadoDeCarga<List<Produto>> estado;
  final ControladorDaLista lista;
  final VoidCallback aoRepetir;

  @override
  Widget build(BuildContext context) {
    // O switch exaustivo e a razao de EstadoDeCarga ser selado: um estado
    // novo quebraria a compilacao aqui, em vez de cair num `else` silencioso.
    return switch (estado) {
      Ocioso<List<Produto>>() => const _Instrucao(),
      Carregando<List<Produto>>() =>
        const Center(child: CircularProgressIndicator()),
      ComErro<List<Produto>>(:final erro) => Padding(
          padding: const EdgeInsets.all(32),
          child: PainelDeErro(erro: erro, aoRepetir: aoRepetir),
        ),
      Pronto<List<Produto>>(:final dados) when dados.isEmpty =>
        const _NadaEncontrado(),
      Pronto<List<Produto>>(:final dados) => ListenableBuilder(
          listenable: lista,
          builder: (context, _) => ListView.separated(
            padding: const EdgeInsets.fromLTRB(20, 6, 20, 24),
            itemCount: dados.length,
            separatorBuilder: (_, __) => const SizedBox(height: 10),
            itemBuilder: (context, indice) => _CartaoDeProduto(
              produto: dados[indice],
              jaNaLista: lista.contem(dados[indice].gtin),
              aoAdicionar: () => _adicionar(context, dados[indice]),
            ),
          ),
        ),
    };
  }

  void _adicionar(BuildContext context, Produto produto) {
    lista.adicionar(produto);
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text('${produto.descricao} entrou na lista'),
          duration: const Duration(seconds: 2),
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
                Text(produto.descricao, style: estilos.titleMedium),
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
                ? 'Somar mais um ${produto.descricao}'
                : 'Adicionar ${produto.descricao}',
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
