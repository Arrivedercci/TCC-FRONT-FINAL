import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../dominio/entidades/lista_de_compras.dart';
import '../../dominio/repositorios/deposito_da_lista.dart';
import '../dto/lista_dto.dart';

/// Guarda a lista em `shared_preferences` — `localStorage` na web, XML no
/// Android. E armazenamento do proprio aparelho: nada sai para a rede.
///
/// A chave carrega a versao do formato. Se o formato mudar, a chave muda, e o
/// que estava gravado e simplesmente ignorado em vez de lido errado — o modo
/// de falha pior, porque produz uma lista plausivel e incorreta.
class DepositoDaListaEmPreferencias implements DepositoDaLista {
  const DepositoDaListaEmPreferencias();

  static const String chave = 'mercador.lista.v1';

  @override
  Future<ListaDeCompras> ler() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final bruto = prefs.getString(chave);
      if (bruto == null || bruto.isEmpty) return const ListaDeCompras.vazia();
      return ListaDto.doJson(jsonDecode(bruto) as Map<String, Object?>);
    } on Object catch (erro) {
      // Qualquer coisa: armazenamento bloqueado (aba anonima), JSON corrompido,
      // formato de uma versao que nao existe mais. A lista volta vazia e o app
      // abre. Travar o app na abertura por causa do que foi gravado antes seria
      // transformar uma conveniencia num ponto de falha.
      debugPrint('Nao foi possivel ler a lista guardada: $erro');
      return const ListaDeCompras.vazia();
    }
  }

  @override
  Future<void> gravar(ListaDeCompras lista) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(chave, jsonEncode(ListaDto.paraJson(lista)));
    } on Object catch (erro) {
      debugPrint('Nao foi possivel guardar a lista: $erro');
    }
  }
}
