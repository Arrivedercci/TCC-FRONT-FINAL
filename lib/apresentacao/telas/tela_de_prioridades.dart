import 'dart:async';

import 'package:flutter/material.dart';

import '../../app/escopo_do_app.dart';
import '../../core/resultado.dart';
import '../../dominio/entidades/comparacoes_bwm.dart';
import '../../dominio/entidades/pesos_elicitados.dart';
import '../../dominio/entidades/prioridades.dart';
import '../../dominio/entidades/recomendacao.dart' show Criterio;
import '../estado/controlador_de_prioridades.dart';
import '../estado/estado_de_carga.dart';
import '../formato/formatos.dart';
import '../tema/cores.dart';
import '../tema/tema_mercador.dart';
import '../widgets/avisos.dart';
import '../widgets/botoes.dart';

/// Elicitacao de pesos pelo BWM (Rezaei, 2015).
///
/// Sao cinco perguntas: qual criterio e o mais importante, qual e o menos, e
/// tres comparacoes numa escala de 1 a 9. Com tres criterios o metodo pede
/// 2n-3 = 3 comparacoes distintas — o formulario tem quatro celulas, mas
/// a_BW aparece nos dois vetores e e a mesma comparacao.
///
/// As tres perguntas de escala ficam numa pagina so, nao num passo a passo. E
/// de proposito: o respondente precisa ver as tres juntas para manter a relacao
/// em vista. Esconder uma de cada vez produz mais contradicao, e contradicao
/// aqui nao e erro de interface — e dado que entra no xi.
class TelaDePrioridades extends StatefulWidget {
  const TelaDePrioridades({super.key});

  @override
  State<TelaDePrioridades> createState() => _TelaDePrioridadesState();
}

class _TelaDePrioridadesState extends State<TelaDePrioridades> {
  ControladorDePrioridades? _prioridades;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final escopo = EscopoDoApp.de(context);
    _prioridades ??= ControladorDePrioridades(
      elicitarPesos: escopo.dependencias.elicitarPesos,
      // Reabre com o que foi respondido da ultima vez, se houver. Quem sabe
      // disso e o controlador das prioridades em uso, que leu do aparelho na
      // abertura do app.
      respostasAnteriores: escopo.prioridades.respostasAnteriores,
    );
  }

  @override
  void dispose() {
    _prioridades?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final prioridades = _prioridades!;

    return Scaffold(
      appBar: AppBar(title: const Text('Minhas prioridades')),
      body: SafeArea(
        top: false,
        child: ListenableBuilder(
          listenable: prioridades,
          builder: (context, _) => _Formulario(prioridades: prioridades),
        ),
      ),
    );
  }
}

class _Formulario extends StatelessWidget {
  const _Formulario({required this.prioridades});

  final ControladorDePrioridades prioridades;

  /// O que cada criterio significa no calculo. Sem isto, "completude" nao diz
  /// nada a quem nunca leu o modelo, e a resposta vira chute.
  static const Map<Criterio, String> _descricoes = {
    Criterio.preco: 'o custo da cesta inteira',
    Criterio.distancia: 'quão longe fica de você',
    Criterio.completude: 'quantos itens da sua lista o mercado tem',
  };

  @override
  Widget build(BuildContext context) {
    final estilos = Theme.of(context).textTheme;
    final medio = prioridades.medio;
    final emUso = EscopoDoApp.de(context).prioridades.emUso;
    final anteriores = emUso is PrioridadesPersonalizadas ? emUso : null;

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 4, 20, 28),
      children: [
        Text(
          'Os pesos padrão vêm de uma elicitação com o autor do trabalho. '
          'Responda abaixo para o ranking usar as suas prioridades.',
          style: estilos.bodySmall,
        ),
        if (anteriores != null) ...[
          const SizedBox(height: 8),
          Text(
            'Você respondeu isto em '
            '${Formatos.data(anteriores.elicitadasEm)}. O formulário abriu '
            'com as suas respostas: ajuste o que quiser e calcule de novo.',
            style: estilos.bodySmall?.copyWith(color: Cores.verdeEscuro),
          ),
        ],
        const SizedBox(height: 20),

        _Pergunta(
          numero: 1,
          texto: 'Qual é o MAIS importante para você?',
          child: _EscolhaDeCriterio(
            descricoes: _descricoes,
            selecionado: prioridades.melhor,
            // O pior nao pode ser oferecido como melhor: a mesma escolha nos
            // dois lugares e resposta impossivel, nao contradicao.
            bloqueado: prioridades.pior,
            aoEscolher: prioridades.definirMelhor,
          ),
        ),

        _Pergunta(
          numero: 2,
          texto: 'E qual é o MENOS importante?',
          child: _EscolhaDeCriterio(
            descricoes: _descricoes,
            selecionado: prioridades.pior,
            bloqueado: prioridades.melhor,
            aoEscolher: prioridades.definirPior,
          ),
        ),

        if (!prioridades.podeResponderEscala)
          Padding(
            padding: const EdgeInsets.only(top: 4),
            child: Text(
              'As próximas perguntas comparam os critérios aos pares, então '
              'elas aparecem depois que você escolher o mais e o menos '
              'importante.',
              style: estilos.bodySmall,
            ),
          )
        else ...[
          _Pergunta(
            numero: 3,
            texto: 'Quantas vezes ${prioridades.melhor!.rotulo} importa mais '
                'que ${medio!.rotulo}?',
            child: _EscolhaDeEscala(
              selecionado: prioridades.melhorSobreMedio,
              aoEscolher: prioridades.definirMelhorSobreMedio,
            ),
          ),
          _Pergunta(
            numero: 4,
            texto: 'Quantas vezes ${prioridades.melhor!.rotulo} importa mais '
                'que ${prioridades.pior!.rotulo}?',
            child: _EscolhaDeEscala(
              selecionado: prioridades.melhorSobrePior,
              aoEscolher: prioridades.definirMelhorSobrePior,
            ),
          ),
          _Pergunta(
            numero: 5,
            texto: 'Quantas vezes ${medio.rotulo} importa mais que '
                '${prioridades.pior!.rotulo}?',
            child: _EscolhaDeEscala(
              selecionado: prioridades.medioSobrePior,
              aoEscolher: prioridades.definirMedioSobrePior,
            ),
          ),
          const SizedBox(height: 6),
          _Acao(prioridades: prioridades),
        ],

        const SizedBox(height: 18),
        // ESTE AVISO MUDOU DE CONTEUDO. Antes ele dizia que as respostas nao
        // eram guardadas, e a razao era a pendencia de comite de etica do
        // painel de respondentes. O painel foi descartado: o BWM no app virou
        // recurso de personalizacao, nao instrumento de coleta, e aí guardar
        // no proprio aparelho o que a pessoa respondeu sobre si mesma nao e
        // coleta de dados para pesquisa. O que o aviso promete agora e o
        // limite que de fato existe — o aparelho.
        const Aviso(
          icone: Icons.lock_outline,
          texto: 'Suas prioridades ficam salvas só neste aparelho: não há '
              'conta e nada é sincronizado. As respostas vão ao servidor para '
              'o cálculo dos pesos e não ficam guardadas lá. Você pode apagar '
              'as suas prioridades quando quiser.',
        ),
        if (anteriores != null) ...[
          const SizedBox(height: 12),
          const _VoltarAoPadrao(),
        ],
      ],
    );
  }
}

/// Apaga as prioridades do aparelho e volta ao vetor do servidor.
///
/// Existe aqui, e nao so no ranking, porque a tela de prioridades passou a ser
/// alcancavel da tela inicial, onde nao ha ranking nenhum: quem entrou por ali
/// precisa poder desfazer sem antes montar uma lista.
class _VoltarAoPadrao extends StatefulWidget {
  const _VoltarAoPadrao();

  @override
  State<_VoltarAoPadrao> createState() => _VoltarAoPadraoState();
}

class _VoltarAoPadraoState extends State<_VoltarAoPadrao> {
  Future<void> _limpar() async {
    final escopo = EscopoDoApp.de(context);
    final resultado = await escopo.prioridades.voltarAoPadrao();
    if (!mounted) return;

    // Falhou em apagar: nada muda, nem na tela nem no aparelho. Fechar a tela
    // mostrando "padrao" com o registro ainda gravado faria as prioridades
    // antigas voltarem na proxima abertura.
    if (resultado case Falha(:final erro)) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(erro.mensagem)));
      return;
    }
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) => BotaoSecundario(
        rotulo: 'Voltar às prioridades padrão',
        aoTocar: () => unawaited(_limpar()),
      );
}

class _Pergunta extends StatelessWidget {
  const _Pergunta({
    required this.numero,
    required this.texto,
    required this.child,
  });

  final int numero;
  final String texto;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 22),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '$numero. $texto',
            style: Theme.of(context)
                .textTheme
                .bodyMedium
                ?.comPeso(FontWeight.w600),
          ),
          const SizedBox(height: 10),
          child,
        ],
      ),
    );
  }
}

class _EscolhaDeCriterio extends StatelessWidget {
  const _EscolhaDeCriterio({
    required this.descricoes,
    required this.selecionado,
    required this.bloqueado,
    required this.aoEscolher,
  });

  final Map<Criterio, String> descricoes;
  final Criterio? selecionado;
  final Criterio? bloqueado;
  final void Function(Criterio) aoEscolher;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final criterio in Criterio.values)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: _Linha(
              rotulo: criterio.rotulo,
              detalhe: descricoes[criterio] ?? '',
              selecionada: selecionado == criterio,
              aoTocar: criterio == bloqueado ? null : () => aoEscolher(criterio),
            ),
          ),
      ],
    );
  }
}

class _EscolhaDeEscala extends StatelessWidget {
  const _EscolhaDeEscala({required this.selecionado, required this.aoEscolher});

  final int? selecionado;
  final void Function(int) aoEscolher;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Os valores vem dos ancoras: uma lista so, sem como divergir.
        for (final ancora in ComparacoesBwm.ancoras.entries)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: _Linha(
              rotulo: '${ancora.key}',
              detalhe: ancora.value,
              selecionada: selecionado == ancora.key,
              aoTocar: () => aoEscolher(ancora.key),
            ),
          ),
      ],
    );
  }
}

/// Uma opcao de resposta. Linha larga em vez de pilula: os ancoras verbais sao
/// longos ("muito fortemente mais") e e o ancora, nao o numero, que o
/// respondente deve ler.
class _Linha extends StatelessWidget {
  const _Linha({
    required this.rotulo,
    required this.detalhe,
    required this.selecionada,
    required this.aoTocar,
  });

  final String rotulo;
  final String detalhe;
  final bool selecionada;
  final VoidCallback? aoTocar;

  @override
  Widget build(BuildContext context) {
    final desabilitada = aoTocar == null;

    return Semantics(
      selected: selecionada,
      button: true,
      enabled: !desabilitada,
      child: Material(
        color: selecionada ? Cores.verde : Cores.superficie,
        borderRadius: BorderRadius.circular(10),
        child: InkWell(
          onTap: aoTocar,
          borderRadius: BorderRadius.circular(10),
          child: Container(
            constraints: const BoxConstraints(minHeight: 46),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              border: Border.all(
                color: selecionada ? Cores.verde : Cores.borda,
              ),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Row(
              children: [
                Text(
                  rotulo,
                  style: TextStyle(
                    fontSize: 14.5,
                    color: selecionada
                        ? Colors.white
                        : desabilitada
                            ? Cores.tintaSuave
                            : Cores.tinta,
                  ).comPeso(FontWeight.w600),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    detalhe,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 12.5,
                      color: selecionada
                          ? Colors.white70
                          : Cores.tintaSuave,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Acao extends StatelessWidget {
  const _Acao({required this.prioridades});

  final ControladorDePrioridades prioridades;

  @override
  Widget build(BuildContext context) {
    return switch (prioridades.estado) {
      Carregando<PesosElicitados>() =>
        const Center(child: CircularProgressIndicator()),
      ComErro<PesosElicitados>(:final erro) => PainelDeErro(
          erro: erro,
          aoRepetir: () => unawaited(prioridades.calcular()),
        ),
      Pronto<PesosElicitados>(:final dados) =>
        _Resultado(elicitados: dados, prioridades: prioridades),
      Ocioso<PesosElicitados>() => BotaoPrimario(
          rotulo: 'Calcular meus pesos',
          aoTocar: prioridades.completo
              ? () => unawaited(prioridades.calcular())
              : null,
        ),
    };
  }
}

class _Resultado extends StatefulWidget {
  const _Resultado({required this.elicitados, required this.prioridades});

  final PesosElicitados elicitados;
  final ControladorDePrioridades prioridades;

  @override
  State<_Resultado> createState() => _ResultadoState();
}

class _ResultadoState extends State<_Resultado> {
  bool _salvando = false;

  /// Adota o vetor e grava as respostas que o produziram.
  ///
  /// O par (respostas, vetor) e gravado junto, nunca o vetor sozinho: e o que
  /// mantem a procedencia do que o app envia ao servidor. Se por algum motivo
  /// as respostas calculadas nao estiverem ali, nao se grava nada — e falha
  /// calada em vez de meia gravacao, e nao deve ocorrer, porque o estado
  /// `Pronto` so existe depois de um calculo bem-sucedido.
  Future<void> _usar() async {
    final respostas = widget.prioridades.respostasCalculadas;
    if (respostas == null) return;

    setState(() => _salvando = true);

    final escopo = EscopoDoApp.de(context);
    final resultado = await escopo.prioridades.adotar(
      respostas: respostas,
      elicitados: widget.elicitados,
    );
    if (!mounted) return;

    // As prioridades valem para esta sessao de qualquer forma: exigir gravacao
    // bem-sucedida tiraria o recurso de quem navega em aba anonima, onde o
    // armazenamento e recusado por projeto. O que nao pode e o app dizer que
    // salvou — e por isso o aviso, e por isso `guardadas` fica falso.
    if (resultado case Falha(:final erro)) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(erro.mensagem)));
    }
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final estilos = Theme.of(context).textTheme;
    final elicitados = widget.elicitados;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Wrap(
          spacing: 6,
          runSpacing: 6,
          children: [
            for (final criterio in Criterio.values)
              _Pilula(
                texto: '${criterio.rotulo} '
                    '${Formatos.porcentagem(elicitados.pesos.de(criterio))}',
              ),
          ],
        ),
        const SizedBox(height: 10),

        // O xi e informado sempre, inclusive quando e zero: ele e o indicador
        // de consistencia do metodo, e e o que a monografia reporta.
        Text(
          elicitados.xi == 0
              ? 'Suas respostas são perfeitamente consistentes (ξ = 0).'
              : 'Índice de inconsistência ξ = '
                  '${elicitados.xi.toStringAsFixed(3).replaceAll('.', ',')}. '
                  'Alguma inconsistência é normal e não invalida o resultado.',
          style: estilos.bodySmall,
        ),

        // O aviso olha a ORDEM, nao o xi. Quem decide e o servidor: foi medido
        // que o xi nao separa os casos contraditorios, entao limiar sobre ele
        // erraria nas duas direcoes.
        if (elicitados.mereceRevisao) ...[
          const SizedBox(height: 12),
          const Aviso(
            icone: Icons.help_outline,
            texto: 'Suas respostas se contradizem: o critério que você marcou '
                'como mais importante não ficou com o maior peso. Vale revisar '
                'as três últimas perguntas — ou seguir assim, se for isso '
                'mesmo que você quis dizer.',
          ),
        ],

        const SizedBox(height: 14),
        BotaoPrimario(
          rotulo: 'Usar e salvar neste aparelho',
          aoTocar: _salvando ? null : () => unawaited(_usar()),
        ),
      ],
    );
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
