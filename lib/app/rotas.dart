import 'package:flutter/material.dart';

import '../apresentacao/telas/tela_da_lista.dart';
import '../apresentacao/telas/tela_de_busca.dart';
import '../apresentacao/telas/tela_de_localizacao.dart';
import '../apresentacao/telas/tela_de_prioridades.dart';
import '../apresentacao/telas/tela_de_ranking.dart';
import '../apresentacao/telas/tela_do_mercado.dart';
import '../dominio/entidades/recomendacao.dart';

/// Navegacao tipada.
///
/// Rotas por nome exigem passar argumentos como `Object?` e desembrulhar com
/// cast na outra ponta: o compilador nao ajuda e o erro so aparece rodando.
/// Estas funcoes tem assinatura, entao passar um mercado onde se espera outra
/// coisa nao compila.
abstract final class Rotas {
  static Widget telaInicial() => const TelaDaLista();

  static Future<void> abrirBusca(BuildContext context) =>
      Navigator.of(context).push<void>(
        MaterialPageRoute(builder: (_) => const TelaDeBusca()),
      );

  static Future<void> abrirLocalizacao(BuildContext context) =>
      Navigator.of(context).push<void>(
        MaterialPageRoute(builder: (_) => const TelaDeLocalizacao()),
      );

  static Future<void> abrirPrioridades(BuildContext context) =>
      Navigator.of(context).push<void>(
        MaterialPageRoute(builder: (_) => const TelaDePrioridades()),
      );

  static Future<void> abrirRanking(BuildContext context) =>
      Navigator.of(context).push<void>(
        MaterialPageRoute(builder: (_) => const TelaDeRanking()),
      );

  static Future<void> abrirMercado(
    BuildContext context,
    MercadoRecomendado mercado,
  ) =>
      Navigator.of(context).push<void>(
        MaterialPageRoute(builder: (_) => TelaDoMercado(mercado: mercado)),
      );
}
