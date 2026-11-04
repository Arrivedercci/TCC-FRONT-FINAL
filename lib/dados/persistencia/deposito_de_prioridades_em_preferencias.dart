import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../core/erros.dart';
import '../../core/resultado.dart';
import '../../dominio/entidades/prioridades.dart';
import '../../dominio/repositorios/deposito_de_prioridades.dart';
import '../dto/prioridades_dto.dart';

/// Guarda as prioridades em `shared_preferences` — `localStorage` na web, XML
/// no Android. É armazenamento do próprio aparelho: nada sai para a rede, e não
/// existe sincronização entre aparelhos porque não existe conta.
///
/// A chave carrega a versão do formato, como a da lista. Se o formato mudar, a
/// chave muda, e o que estava gravado é ignorado em vez de lido errado.
class DepositoDePrioridadesEmPreferencias implements DepositoDePrioridades {
  const DepositoDePrioridadesEmPreferencias();

  static const String chave = 'mercador.prioridades.v1';

  @override
  Future<Resultado<Prioridades>> carregar() async {
    final SharedPreferences prefs;
    try {
      prefs = await SharedPreferences.getInstance();
    } on Object catch (erro) {
      // O armazenamento não respondeu. É a única falha de verdade na leitura, e
      // sobe como falha para que a tela possa dizer que não dá para guardar
      // nada neste aparelho — em vez de a pessoa salvar e perder depois.
      debugPrint('Armazenamento indisponível ao ler prioridades: $erro');
      return const Falha(ArmazenamentoIndisponivel());
    }

    final bruto = prefs.getString(chave);
    if (bruto == null || bruto.isEmpty) {
      return const Sucesso(PrioridadesPadrao());
    }

    try {
      final Object? json = jsonDecode(bruto);
      if (json is! Map<String, Object?>) {
        throw const FormatException('o registro não é um objeto');
      }
      return Sucesso(PrioridadesDto.doJson(json));
    } on Object catch (erro) {
      // Registro ilegível: corrompido, de outra versão do formato, com pesos
      // que não somam 1. Isto NÃO é falha de armazenamento — o armazenamento
      // respondeu, e o que há nele não serve. É apagado aqui mesmo, para não
      // ser reexaminado a cada abertura, e o app segue com o padrão.
      debugPrint('Prioridades guardadas ilegíveis, descartando: $erro');
      await _descartar(prefs);
      return const Sucesso(PrioridadesPadrao());
    }
  }

  @override
  Future<Resultado<Prioridades>> salvar(
    PrioridadesPersonalizadas prioridades,
  ) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(
        chave,
        jsonEncode(PrioridadesDto.paraJson(prioridades)),
      );
      return Sucesso(prioridades);
    } on Object catch (erro) {
      debugPrint('Não foi possível guardar as prioridades: $erro');
      return const Falha(ArmazenamentoIndisponivel());
    }
  }

  @override
  Future<Resultado<Prioridades>> limpar() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(chave);
      return const Sucesso(PrioridadesPadrao());
    } on Object catch (erro) {
      // Aqui o erro sobe, ao contrário de `_descartar`: o usuário PEDIU para
      // voltar ao padrão, e se o registro continuar no aparelho ele volta na
      // próxima abertura. Falhar em silêncio desfaria a escolha dele depois.
      debugPrint('Não foi possível apagar as prioridades: $erro');
      return const Falha(ArmazenamentoIndisponivel());
    }
  }

  /// Apaga um registro que não serve, sem deixar o erro escapar: quem chama já
  /// decidiu devolver o padrão, e não ter conseguido apagar não muda isso.
  Future<void> _descartar(SharedPreferences prefs) async {
    try {
      await prefs.remove(chave);
    } on Object catch (erro) {
      debugPrint('Não foi possível descartar o registro ilegível: $erro');
    }
  }
}
