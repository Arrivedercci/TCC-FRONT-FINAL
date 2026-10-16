import 'dart:async';

import 'package:flutter/material.dart';

import '../../app/escopo_do_app.dart';
import '../../dominio/entidades/comparacoes_bwm.dart';
import '../../dominio/entidades/pesos_elicitados.dart';
import '../../dominio/entidades/recomendacao.dart' show Criterio;
import '../estado/controlador_de_prioridades.dart';
import '../estado/estado_de_carga.dart';
import '../formato/formatos.dart';
import '../tema/cores.dart';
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
    _prioridades ??= ControladorDePrioridades(
      elicitarPesos: EscopoDoApp.de(context).dependencias.elicitarPesos,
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

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 4, 20, 28),
      children: [
        Text(
          'Os pesos padrão vêm de uma elicitação com o autor do trabalho. '
          'Responda abaixo para o ranking usar as suas prioridades.',
          style: estilos.bodySmall,
        ),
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
        const Aviso(
          icone: Icons.lock_outline,
          texto: 'Suas respostas não são guardadas. Elas servem para calcular '
              'os pesos desta consulta e são descartadas junto com ela.',
        ),
      ],
    );
  }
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
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  fontWeight: FontWeight.w600,
                ),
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
                    fontWeight: FontWeight.w600,
                    color: selecionada
                        ? Colors.white
                        : desabilitada
                            ? Cores.tintaSuave
                            : Cores.tinta,
                  ),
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

class _Resultado extends StatelessWidget {
  const _Resultado({required this.elicitados, required this.prioridades});

  final PesosElicitados elicitados;
  final ControladorDePrioridades prioridades;

  @override
  Widget build(BuildContext context) {
    final estilos = Theme.of(context).textTheme;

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
          rotulo: 'Usar estes pesos',
          aoTocar: () {
            EscopoDoApp.de(context).recomendacao.adotarPesos(elicitados);
            Navigator.of(context).pop();
          },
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
            fontWeight: FontWeight.w600,
            color: Cores.tintaMedia,
          ),
        ),
      );
}
