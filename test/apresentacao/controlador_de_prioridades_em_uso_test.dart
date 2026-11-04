import 'package:flutter_test/flutter_test.dart';
import 'package:mercador_app/apresentacao/estado/controlador_de_prioridades_em_uso.dart';
import 'package:mercador_app/apresentacao/estado/estado_de_carga.dart';
import 'package:mercador_app/core/erros.dart';
import 'package:mercador_app/core/resultado.dart';
import 'package:mercador_app/dominio/entidades/comparacoes_bwm.dart';
import 'package:mercador_app/dominio/entidades/pesos_elicitados.dart';
import 'package:mercador_app/dominio/entidades/prioridades.dart';
import 'package:mercador_app/dominio/entidades/recomendacao.dart';
import 'package:mercador_app/dominio/repositorios/deposito_de_prioridades.dart';

ComparacoesBwm _respostas() => ComparacoesBwm(
      melhor: Criterio.completude,
      pior: Criterio.distancia,
      melhorSobreMedio: 3,
      melhorSobrePior: 5,
      medioSobrePior: 3,
    );

const _elicitados = PesosElicitados(
  pesos: Pesos(preco: 0.25, distancia: 0.15, completude: 0.6),
  xi: 0.0888,
  ordemPreservada: true,
  mereceRevisao: false,
);

PrioridadesPersonalizadas _guardadas() => PrioridadesPersonalizadas(
      respostas: _respostas(),
      elicitados: _elicitados,
      elicitadasEm: DateTime(2026, 10, 1),
    );

/// Deposito em memoria. Conta as operacoes porque o que importa em metade dos
/// casos nao e o valor devolvido, e sim se o aparelho foi tocado.
class _DepositoEmMemoria implements DepositoDePrioridades {
  _DepositoEmMemoria([this._guardado = const PrioridadesPadrao()]);

  Prioridades _guardado;
  int gravacoes = 0;
  int limpezas = 0;
  bool recusaLimpar = false;

  @override
  Future<Resultado<Prioridades>> carregar() async => Sucesso(_guardado);

  @override
  Future<Resultado<Prioridades>> salvar(
    PrioridadesPersonalizadas prioridades,
  ) async {
    gravacoes++;
    _guardado = prioridades;
    return Sucesso(prioridades);
  }

  @override
  Future<Resultado<Prioridades>> limpar() async {
    limpezas++;
    if (recusaLimpar) return const Falha(ArmazenamentoIndisponivel());
    _guardado = const PrioridadesPadrao();
    return const Sucesso(PrioridadesPadrao());
  }
}

/// O aparelho que nao aceita nada: aba anonima, dados do site bloqueados.
class _DepositoQueRecusa implements DepositoDePrioridades {
  @override
  Future<Resultado<Prioridades>> carregar() async =>
      const Falha(ArmazenamentoIndisponivel());

  @override
  Future<Resultado<Prioridades>> salvar(
    PrioridadesPersonalizadas prioridades,
  ) async =>
      const Falha(ArmazenamentoIndisponivel());

  @override
  Future<Resultado<Prioridades>> limpar() async =>
      const Falha(ArmazenamentoIndisponivel());
}

ControladorDePrioridadesEmUso _controlador(DepositoDePrioridades deposito) =>
    ControladorDePrioridadesEmUso(
      deposito: deposito,
      agora: () => DateTime(2026, 11, 3, 14, 30),
    );

void main() {
  test('antes de restaurar nao oferece vetor nenhum', () {
    final controlador = _controlador(_DepositoEmMemoria());

    // Carregando, e nao ocioso: a tela inicial precisa saber que ainda nao sabe,
    // para nao dizer "padrao" e trocar por "suas" um instante depois.
    expect(controlador.estado, isA<Carregando<Prioridades>>());
    expect(controlador.pesosEmUso, isNull);
    expect(controlador.personalizadas, isFalse);
  });

  test('sem nada guardado, fica no padrao e nao envia vetor', () async {
    final controlador = _controlador(_DepositoEmMemoria());
    await controlador.restaurar();

    expect(controlador.estado, isA<Pronto<Prioridades>>());
    expect(controlador.emUso, isA<PrioridadesPadrao>());
    expect(controlador.pesosEmUso, isNull);
    expect(controlador.respostasAnteriores, isNull);
    expect(controlador.guardadas, isTrue);
  });

  test('restaurar traz as respostas e o vetor que estavam guardados', () async {
    final controlador = _controlador(_DepositoEmMemoria(_guardadas()));
    await controlador.restaurar();

    expect(controlador.personalizadas, isTrue);
    expect(controlador.pesosEmUso?.completude, 0.6);
    // As respostas voltam porque e com elas que o formulario reabre preenchido.
    expect(controlador.respostasAnteriores?.melhor, Criterio.completude);
    expect(controlador.respostasAnteriores?.melhorSobrePior, 5);
  });

  test('adotar grava e passa a valer', () async {
    final deposito = _DepositoEmMemoria();
    final controlador = _controlador(deposito);
    await controlador.restaurar();

    var avisos = 0;
    controlador.addListener(() => avisos++);

    final resultado = await controlador.adotar(
      respostas: _respostas(),
      elicitados: _elicitados,
    );

    expect(resultado, isA<Sucesso<Prioridades>>());
    expect(deposito.gravacoes, 1);
    expect(avisos, 1);
    expect(controlador.personalizadas, isTrue);
    expect(controlador.guardadas, isTrue);
    expect(controlador.pesosEmUso?.completude, 0.6);
    // A data vem do relogio injetado, nao do da maquina que roda a suite.
    final emUso = controlador.emUso as PrioridadesPersonalizadas;
    expect(emUso.elicitadasEm, DateTime(2026, 11, 3, 14, 30));

    // E sobrevive a uma releitura: foi para o deposito, nao so para a memoria.
    final outro = _controlador(deposito);
    await outro.restaurar();
    expect(outro.personalizadas, isTrue);
  });

  test('voltar ao padrao limpa e o vetor volta a ser nulo', () async {
    final deposito = _DepositoEmMemoria(_guardadas());
    final controlador = _controlador(deposito);
    await controlador.restaurar();
    expect(controlador.personalizadas, isTrue);

    final resultado = await controlador.voltarAoPadrao();

    expect(resultado, isA<Sucesso<Prioridades>>());
    expect(deposito.limpezas, 1);
    expect(controlador.emUso, isA<PrioridadesPadrao>());
    expect(controlador.pesosEmUso, isNull);
    expect(controlador.respostasAnteriores, isNull);
  });

  group('quando o aparelho recusa o armazenamento', () {
    test('restaurar registra o erro e segue no padrao', () async {
      final controlador = _controlador(_DepositoQueRecusa());
      await controlador.restaurar();

      expect(controlador.estado, isA<ComErro<Prioridades>>());
      // O que VALE e o padrao, porque e o que a requisicao vai usar. O erro
      // existe para a tela poder dizer que nada sera salvo, nao para mudar o
      // ranking.
      expect(controlador.emUso, isA<PrioridadesPadrao>());
      expect(controlador.pesosEmUso, isNull);
      expect(controlador.guardadas, isFalse);
    });

    test('adotar vale na sessao, mas nao se diz guardada', () async {
      final controlador = _controlador(_DepositoQueRecusa());
      await controlador.restaurar();

      final resultado = await controlador.adotar(
        respostas: _respostas(),
        elicitados: _elicitados,
      );

      // Exigir gravacao bem-sucedida tiraria o recurso de quem navega em aba
      // anonima. O erro sobe para a tela avisar; o vetor passa a valer.
      expect(resultado, isA<Falha<Prioridades>>());
      expect(controlador.personalizadas, isTrue);
      expect(controlador.pesosEmUso?.completude, 0.6);
      expect(controlador.guardadas, isFalse);
    });

    test('se a limpeza falha, o que vale continua sendo o personalizado',
        () async {
      final deposito = _DepositoEmMemoria(_guardadas())..recusaLimpar = true;
      final controlador = _controlador(deposito);
      await controlador.restaurar();

      final resultado = await controlador.voltarAoPadrao();

      // Mostrar "padrao" com o registro ainda no aparelho faria as prioridades
      // antigas ressurgirem na proxima abertura, desfazendo a escolha da pessoa
      // sem que ela pedisse.
      expect(resultado, isA<Falha<Prioridades>>());
      expect(controlador.personalizadas, isTrue);
      expect(controlador.pesosEmUso?.completude, 0.6);
    });
  });
}
