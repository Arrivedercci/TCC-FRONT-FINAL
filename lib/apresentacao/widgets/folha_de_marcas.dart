import 'package:flutter/material.dart';

import '../../dominio/entidades/chave_da_lista.dart';
import '../../dominio/entidades/classe_de_produto.dart';
import '../tema/cores.dart';
import '../tema/tema_mercador.dart';
import 'botoes.dart';

/// Abre a folha de marcas de um item de classe e devolve o conjunto aceito.
///
/// Devolve nulo quando a pessoa fecha sem confirmar — fechar nao e o mesmo que
/// aceitar o que estava marcado na hora, e tratar como igual gravaria uma
/// escolha que ela nao fez.
Future<Set<int>?> abrirFolhaDeMarcas(
  BuildContext context, {
  required ItemPorClasse chave,
}) {
  return showModalBottomSheet<Set<int>>(
    context: context,
    // A classe da farinha de trigo tem nove marcas; sem isto a folha para na
    // metade da tela e a lista rola dentro de um espaco de 200 pixels.
    isScrollControlled: true,
    backgroundColor: Cores.superficie,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
    ),
    builder: (context) => _FolhaDeMarcas(chave: chave),
  );
}

class _FolhaDeMarcas extends StatefulWidget {
  const _FolhaDeMarcas({required this.chave});

  final ItemPorClasse chave;

  @override
  State<_FolhaDeMarcas> createState() => _FolhaDeMarcasState();
}

class _FolhaDeMarcasState extends State<_FolhaDeMarcas> {
  late final Set<int> _aceitos = {...widget.chave.gtinsAceitos};

  /// A ULTIMA marcada nao pode ser desmarcada.
  ///
  /// Conjunto aceito vazio significaria "aceito nenhuma marca", que nao e uma
  /// consulta que faca sentido fazer, e o servidor recusa com 400
  /// (`isConjuntoAceitoCoerente`). As alternativas eram deixar desmarcar e
  /// mostrar erro ao confirmar — uma caixa de erro para um toque numa
  /// caixinha — ou deixar desmarcar e tratar vazio como "todas", que e o
  /// oposto do que a pessoa acabou de fazer. Desabilitar diz a regra no lugar
  /// onde ela vale, antes de a pessoa errar.
  bool _podeDesmarcar(int gtin) => !(_aceitos.length == 1 && _aceitos.contains(gtin));

  void _alternar(int gtin, {required bool marcar}) {
    if (!marcar && !_podeDesmarcar(gtin)) return;
    setState(() {
      if (marcar) {
        _aceitos.add(gtin);
      } else {
        _aceitos.remove(gtin);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final estilos = Theme.of(context).textTheme;
    final classe = widget.chave.classe;

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 14, 20, 14),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: Container(
                width: 36,
                height: 4,
                decoration: BoxDecoration(
                  color: Cores.borda,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 16),
            Text(classe.rotulo, style: estilos.titleMedium),
            const SizedBox(height: 4),
            Text(
              'Marque as marcas que você aceita. O Mercador conta a mais '
              'barata disponível em cada mercado.',
              style: estilos.bodySmall?.copyWith(color: Cores.tintaSuave),
            ),
            const SizedBox(height: 10),
            Flexible(
              child: ListView(
                shrinkWrap: true,
                padding: EdgeInsets.zero,
                children: _linhas(classe, estilos),
              ),
            ),
            const SizedBox(height: 6),
            Text(
              _resumo(),
              style: estilos.bodySmall
                  ?.copyWith(color: Cores.tintaMedia, fontSize: 12.5)
                  .comPeso(FontWeight.w600),
            ),
            const SizedBox(height: 10),
            BotaoPrimario(
              rotulo: 'Pronto',
              aoTocar: () => Navigator.of(context).pop(_aceitos),
            ),
          ],
        ),
      ),
    );
  }

  /// Uma linha por marca aceitavel.
  ///
  /// Em metodo e nao num `for` dentro da lista por causa da distincao: ela e
  /// consultada duas vezes por linha (no texto e na decisao de mostrar), e um
  /// `for` de colecao nao tem onde guardar o resultado.
  List<Widget> _linhas(ClasseDeProduto classe, TextTheme estilos) {
    final linhas = <Widget>[];
    for (final membro in classe.membros) {
      final marcado = _aceitos.contains(membro.gtin);
      final distincao = classe.distincaoDe(membro.gtin);
      linhas.add(
        CheckboxListTile(
          value: marcado,
          onChanged: marcado && !_podeDesmarcar(membro.gtin)
              ? null
              : (valor) => _alternar(membro.gtin, marcar: valor ?? false),
          title: Text(membro.rotulo, style: estilos.bodyMedium),
          // A distincao vem primeiro quando existe: duas linhas "Betania" com
          // o mesmo nome sao indistinguiveis, e escolher entre elas pelo GTIN
          // e escolher no escuro. O codigo FICA, atras — e o que o leitor de
          // tela tem de unico, e e o que a pessoa compara com a embalagem.
          subtitle: Text(
            distincao == null
                ? 'GTIN ${membro.gtin}'
                : '$distincao · GTIN ${membro.gtin}',
            style: estilos.bodySmall
                ?.copyWith(color: Cores.tintaSuave, fontSize: 11.5),
          ),
          activeColor: Cores.verde,
          contentPadding: EdgeInsets.zero,
          controlAffinity: ListTileControlAffinity.leading,
          dense: true,
        ),
      );
    }
    return linhas;
  }

  /// Diz o EFEITO da escolha, e nao so a contagem. Restringir a uma marca
  /// devolve o problema que a classe existe para resolver (ADR-013 1), e a
  /// pessoa tem direito de saber disso antes de confirmar — e nao depois, ao
  /// ver um ranking com menos mercados e nao entender por que.
  String _resumo() {
    final total = widget.chave.classe.membros.length;
    if (_aceitos.length == total) {
      return 'Todas as $total marcas — mais mercados atendem sua lista.';
    }
    if (_aceitos.length == 1) {
      return '1 de $total marcas — menos mercados vão ter este item.';
    }
    return '${_aceitos.length} de $total marcas.';
  }
}
