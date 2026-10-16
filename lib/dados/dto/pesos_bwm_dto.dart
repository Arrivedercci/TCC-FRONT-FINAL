import '../../dominio/entidades/comparacoes_bwm.dart';
import '../../dominio/entidades/pesos_elicitados.dart';
import '../../dominio/entidades/recomendacao.dart' show Criterio, Pesos;

/// Tradução entre as comparações do domínio e o corpo de /api/pesos/bwm.
abstract final class ComparacoesBwmDto {
  /// O nome na rede é o do enum do servidor, em caixa alta. Fica explícito
  /// numa tabela em vez de sair de `name.toUpperCase()`: assim renomear o
  /// valor em Dart não quebra o contrato em silêncio.
  static const Map<Criterio, String> _nomes = {
    Criterio.preco: 'PRECO',
    Criterio.distancia: 'DISTANCIA',
    Criterio.completude: 'COMPLETUDE',
  };

  static Map<String, Object?> paraJson(ComparacoesBwm c) => {
        'melhor': _nomes[c.melhor],
        'pior': _nomes[c.pior],
        'melhorSobreMedio': c.melhorSobreMedio,
        'melhorSobrePior': c.melhorSobrePior,
        'medioSobrePior': c.medioSobrePior,
      };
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
