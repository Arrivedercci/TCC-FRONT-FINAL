import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:mercador_app/core/resultado.dart';
import 'package:mercador_app/dados/persistencia/deposito_de_prioridades_em_preferencias.dart';
import 'package:mercador_app/dominio/entidades/comparacoes_bwm.dart';
import 'package:mercador_app/dominio/entidades/pesos_elicitados.dart';
import 'package:mercador_app/dominio/entidades/prioridades.dart';
import 'package:mercador_app/dominio/entidades/recomendacao.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _deposito = DepositoDePrioridadesEmPreferencias();
const _chave = DepositoDePrioridadesEmPreferencias.chave;

PrioridadesPersonalizadas _exemplo() => PrioridadesPersonalizadas(
      respostas: ComparacoesBwm(
        melhor: Criterio.completude,
        pior: Criterio.distancia,
        melhorSobreMedio: 3,
        melhorSobrePior: 5,
        medioSobrePior: 3,
      ),
      elicitados: const PesosElicitados(
        pesos: Pesos(preco: 0.25, distancia: 0.15, completude: 0.6),
        xi: 0.0888,
        ordemPreservada: true,
        mereceRevisao: false,
      ),
      elicitadasEm: DateTime(2026, 11, 3, 14, 30),
    );

/// Escreve direto na chave, pelo proprio plugin.
///
/// Passa pela API de verdade em vez de montar o estado inicial do mock: assim o
/// teste nao depende de como `setMockInitialValues` trata o prefixo interno das
/// chaves, que e detalhe de implementacao do plugin.
Future<void> _gravarBruto(String conteudo) async {
  final prefs = await SharedPreferences.getInstance();
  await prefs.setString(_chave, conteudo);
}

Future<String?> _lerBruto() async {
  final prefs = await SharedPreferences.getInstance();
  return prefs.getString(_chave);
}

Prioridades _valorDe(Resultado<Prioridades> resultado) {
  expect(resultado, isA<Sucesso<Prioridades>>());
  return (resultado as Sucesso<Prioridades>).valor;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() => SharedPreferences.setMockInitialValues(<String, Object>{}));

  test('sem nada gravado, as prioridades sao as padrao', () async {
    expect(_valorDe(await _deposito.carregar()), isA<PrioridadesPadrao>());
  });

  test('salvar e carregar devolve as respostas e o vetor', () async {
    final salvo = await _deposito.salvar(_exemplo());
    expect(salvo, isA<Sucesso<Prioridades>>());

    final lidas = _valorDe(await _deposito.carregar());
    expect(lidas, isA<PrioridadesPersonalizadas>());

    final p = lidas as PrioridadesPersonalizadas;
    expect(p.respostas.melhor, Criterio.completude);
    expect(p.respostas.pior, Criterio.distancia);
    expect(p.respostas.melhorSobrePior, 5);
    expect(p.elicitados.pesos.completude, 0.6);
    expect(p.elicitados.xi, 0.0888);
    expect(p.elicitadasEm, DateTime(2026, 11, 3, 14, 30));
    // O vetor enviado no pedido sai daqui, e e o mesmo da elicitacao.
    expect(p.pesos, same(p.elicitados.pesos));
  });

  test('registro corrompido volta ao padrao e sai do aparelho', () async {
    await _gravarBruto('isto nao e json');

    expect(_valorDe(await _deposito.carregar()), isA<PrioridadesPadrao>());
    // Apagar importa: sem isso o registro ilegivel seria reexaminado a cada
    // abertura do app, para sempre.
    expect(await _lerBruto(), isNull);
  });

  test('registro que e json mas nao e objeto volta ao padrao', () async {
    await _gravarBruto('[1, 2, 3]');

    expect(_valorDe(await _deposito.carregar()), isA<PrioridadesPadrao>());
    expect(await _lerBruto(), isNull);
  });

  test('versao desconhecida e descartada', () async {
    await _gravarBruto(jsonEncode({
      'versao': 99,
      'elicitadasEm': '2026-11-03T14:30:00.000',
      'respostas': {
        'melhor': 'COMPLETUDE',
        'pior': 'DISTANCIA',
        'melhorSobreMedio': 3,
        'melhorSobrePior': 5,
        'medioSobrePior': 3,
      },
      'pesos': {'preco': 0.25, 'distancia': 0.15, 'completude': 0.6},
      'xi': 0.0888,
      'ordemPreservada': true,
      'mereceRevisao': false,
    }),);

    expect(_valorDe(await _deposito.carregar()), isA<PrioridadesPadrao>());
    expect(await _lerBruto(), isNull);
  });

  test('pesos que nao somam 1 sao descartados', () async {
    await _gravarBruto(jsonEncode({
      'versao': 1,
      'elicitadasEm': '2026-11-03T14:30:00.000',
      'respostas': {
        'melhor': 'COMPLETUDE',
        'pior': 'DISTANCIA',
        'melhorSobreMedio': 3,
        'melhorSobrePior': 5,
        'medioSobrePior': 3,
      },
      'pesos': {'preco': 0.5, 'distancia': 0.3, 'completude': 0.3},
      'xi': 0.0888,
      'ordemPreservada': true,
      'mereceRevisao': false,
    }),);

    expect(_valorDe(await _deposito.carregar()), isA<PrioridadesPadrao>());
    expect(await _lerBruto(), isNull);
  });

  test('limpar volta ao padrao e apaga o registro', () async {
    await _deposito.salvar(_exemplo());
    expect(await _lerBruto(), isNotNull);

    expect(_valorDe(await _deposito.limpar()), isA<PrioridadesPadrao>());
    expect(await _lerBruto(), isNull);
    expect(_valorDe(await _deposito.carregar()), isA<PrioridadesPadrao>());
  });

  test('limpar o que nao existe nao e erro', () async {
    expect(_valorDe(await _deposito.limpar()), isA<PrioridadesPadrao>());
  });
}
