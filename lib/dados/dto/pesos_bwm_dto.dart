import '../../dominio/entidades/comparacoes_bwm.dart';
import '../../dominio/entidades/pesos_elicitados.dart';
import '../../dominio/entidades/recomendacao.dart' show Criterio, Pesos;

/// Nome de cada critério na rede — e, desde a persistência das prioridades,
/// também no armazenamento do aparelho.
///
/// O nome é o do enum do servidor, em caixa alta, numa tabela explícita em vez
/// de sair de `name.toUpperCase()`: assim renomear o valor em Dart não quebra o
/// contrato em silêncio.
///
/// A MESMA tabela serve aos dois usos de propósito. Duas tabelas para a mesma
/// coisa divergiriam na primeira renomeação, e a consequência de compartilhar
/// está contida: se o nome na rede mudar, o que está gravado no aparelho deixa
/// de ser legível e o app volta às prioridades padrão — perda recuperável, ao
/// contrário de ler um critério como se fosse outro. Se isso acontecer, a
/// versão da chave em `DepositoDePrioridadesEmPreferencias` deve subir.
abstract final class CriterioDto {
  static const Map<Criterio, String> _nomes = {
    Criterio.preco: 'PRECO',
    Criterio.distancia: 'DISTANCIA',
    Criterio.completude: 'COMPLETUDE',
  };

  static String paraNome(Criterio criterio) => _nomes[criterio]!;

  static Criterio doNome(Object? nome) {
    for (final entrada in _nomes.entries) {
      if (entrada.value == nome) return entrada.key;
    }
    throw FormatException('critério desconhecido: $nome');
  }
}

/// Tradução entre as comparações do domínio e o corpo de /api/pesos/bwm, e
/// também o formato em que as respostas ficam gravadas no aparelho.
abstract final class ComparacoesBwmDto {
  static Map<String, Object?> paraJson(ComparacoesBwm c) => {
        'melhor': CriterioDto.paraNome(c.melhor),
        'pior': CriterioDto.paraNome(c.pior),
        'melhorSobreMedio': c.melhorSobreMedio,
        'melhorSobrePior': c.melhorSobrePior,
        'medioSobrePior': c.medioSobrePior,
      };

  /// Usado só na leitura do que está gravado: o servidor nunca manda
  /// comparações para o app.
  ///
  /// Quem valida escala e "melhor diferente de pior" é o construtor de
  /// `ComparacoesBwm`, e ele lança `ArgumentError`. Aqui isso virou
  /// `FormatException`, que é o que a camada de dados trata como registro
  /// ilegível — assim um registro adulterado à mão não chega à apresentação
  /// como erro de programação.
  static ComparacoesBwm doJson(Map<String, Object?> json) {
    int escala(String chave) {
      final valor = json[chave];
      if (valor is! int) {
        throw FormatException('$chave ausente ou não inteiro');
      }
      return valor;
    }

    try {
      return ComparacoesBwm(
        melhor: CriterioDto.doNome(json['melhor']),
        pior: CriterioDto.doNome(json['pior']),
        melhorSobreMedio: escala('melhorSobreMedio'),
        melhorSobrePior: escala('melhorSobrePior'),
        medioSobrePior: escala('medioSobrePior'),
      );
    } on ArgumentError catch (erro) {
      throw FormatException('comparações inválidas: ${erro.message}');
    }
  }
}

abstract final class PesosElicitadosDto {
  static PesosElicitados doJson(Map<String, Object?> json) {
    final pesos = json['pesos'];
    if (pesos is! Map<String, Object?>) {
      throw const FormatException('pesos ausentes');
    }

    double peso(String chave) {
      final valor = pesos[chave];
      if (valor is! num) {
        throw FormatException('peso de $chave ausente ou não numérico');
      }
      return valor.toDouble();
    }

    final xi = json['xi'];
    if (xi is! num) {
      throw const FormatException('xi ausente ou não numérico');
    }

    // `ordemPreservada` e `mereceRevisao` nao recebem default: um default
    // silencioso faria o app parar de avisar sobre resposta contraditoria se o
    // servidor mudasse o nome do campo, e o aviso e o ponto do diagnostico.
    final ordem = json['ordemPreservada'];
    final revisao = json['mereceRevisao'];
    if (ordem is! bool || revisao is! bool) {
      throw const FormatException('diagnóstico de consistência ausente');
    }

    return PesosElicitados(
      pesos: Pesos(
        preco: peso('preco'),
        distancia: peso('distancia'),
        completude: peso('completude'),
      ),
      xi: xi.toDouble(),
      ordemPreservada: ordem,
      mereceRevisao: revisao,
    );
  }
}
