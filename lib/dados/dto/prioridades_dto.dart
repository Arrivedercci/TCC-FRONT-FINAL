import '../../dominio/entidades/pesos_elicitados.dart';
import '../../dominio/entidades/prioridades.dart';
import '../../dominio/entidades/recomendacao.dart' show Pesos;
import 'pesos_bwm_dto.dart';

/// Tradução entre as prioridades personalizadas e o JSON gravado no aparelho.
///
/// ## Por que a validação está aqui e não em `Pesos`
///
/// `Pesos`, no app, é um transporte sem validação: ele recebe o que o servidor
/// mandou, e o servidor é que garante três componentes não negativas somando 1.
/// O que vem do armazenamento local não tem essa garantia — pode ter sido
/// gravado por uma versão anterior do formato, truncado por uma cota cheia ou
/// editado à mão no `localStorage`. Então a checagem acontece na porta de
/// entrada, aqui, e um registro que não passe é tratado como ilegível.
///
/// ## As chaves dos pesos
///
/// São as mesmas da resposta de `/api/pesos/bwm` (`preco`, `distancia`,
/// `completude`), e as das respostas vêm de `ComparacoesBwmDto`. Reaproveitar o
/// formato da rede em vez de inventar outro evita dois formatos para a mesma
/// entidade — o motivo é o mesmo que `ListaDto` registra para o produto.
abstract final class PrioridadesDto {
  /// Versão do conteúdo gravado.
  ///
  /// A versão aparece duas vezes, de propósito: na chave
  /// (`mercador.prioridades.v1`) e aqui dentro. A da chave segmenta o
  /// armazenamento, para que uma versão futura escreva noutro lugar em vez de
  /// sobrescrever; a de dentro é a que detecta um conteúdo que chegou à chave
  /// certa com formato errado. Só a segunda é verificável por leitura, e é
  /// dela que vem a recusa.
  static const int versao = 1;

  /// Folga aceita na soma dos pesos.
  ///
  /// Os pesos do BWM são racionais exatos no servidor e chegam como decimais
  /// arredondados, então a soma raramente é 1,0 em ponto flutuante. A folga
  /// precisa absorver esse arredondamento sem absorver lixo: 1e-6 aceita seis
  /// casas decimais e recusa qualquer vetor que não seja normalizado.
  static const double folgaDaSoma = 1e-6;

  static Map<String, Object?> paraJson(PrioridadesPersonalizadas p) => {
        'versao': versao,
        'elicitadasEm': p.elicitadasEm.toIso8601String(),
        'respostas': ComparacoesBwmDto.paraJson(p.respostas),
        'pesos': {
          'preco': p.elicitados.pesos.preco,
          'distancia': p.elicitados.pesos.distancia,
          'completude': p.elicitados.pesos.completude,
        },
        'xi': p.elicitados.xi,
        'ordemPreservada': p.elicitados.ordemPreservada,
        'mereceRevisao': p.elicitados.mereceRevisao,
      };

  /// Lança `FormatException` em qualquer registro que não sirva. Quem chama
  /// trata isso como "não há prioridades guardadas" — nunca como erro a
  /// mostrar, porque não há nada que o usuário possa fazer a respeito.
  static PrioridadesPersonalizadas doJson(Map<String, Object?> json) {
    final versaoGravada = json['versao'];
    if (versaoGravada != versao) {
      throw FormatException('versão $versaoGravada desconhecida');
    }

    final respostas = json['respostas'];
    if (respostas is! Map<String, Object?>) {
      throw const FormatException('respostas ausentes');
    }

    final quando = json['elicitadasEm'];
    if (quando is! String) {
      throw const FormatException('data da elicitação ausente');
    }
    final elicitadasEm = DateTime.tryParse(quando);
    if (elicitadasEm == null) {
      throw FormatException('data ilegível: $quando');
    }

    final xi = json['xi'];
    if (xi is! num || !xi.isFinite || xi < 0) {
      throw FormatException('xi ausente ou inválido: $xi');
    }

    // Nenhum default para os dois diagnósticos, pela mesma razão que em
    // `PesosElicitadosDto`: um default silencioso faria o app parar de avisar
    // sobre resposta contraditória, e o aviso é o ponto do diagnóstico.
    final ordem = json['ordemPreservada'];
    final revisao = json['mereceRevisao'];
    if (ordem is! bool || revisao is! bool) {
      throw const FormatException('diagnóstico de consistência ausente');
    }

    return PrioridadesPersonalizadas(
      respostas: ComparacoesBwmDto.doJson(respostas),
      elicitados: PesosElicitados(
        pesos: _pesos(json['pesos']),
        xi: xi.toDouble(),
        ordemPreservada: ordem,
        mereceRevisao: revisao,
      ),
      elicitadasEm: elicitadasEm,
    );
  }

  static Pesos _pesos(Object? bruto) {
    if (bruto is! Map<String, Object?>) {
      throw const FormatException('pesos ausentes');
    }

    // Local final em vez de usar `bruto` direto dentro da funcao aninhada: a
    // promocao de tipo de um PARAMETRO so sobrevive a captura por closure
    // porque ele nunca e reatribuido, e depender dessa sutileza para compilar
    // e pedir para quebrar na primeira mexida. E o mesmo molde de
    // `PesosElicitadosDto`.
    final mapa = bruto;

    double umPeso(String chave) {
      final valor = mapa[chave];
      if (valor is! num || !valor.isFinite) {
        throw FormatException('peso de $chave ausente ou não numérico');
      }
      if (valor < 0) {
        throw FormatException('peso negativo em $chave: $valor');
      }
      return valor.toDouble();
    }

    // Os três, sempre, e sem default. Faltar um e entrar zero no lugar daria
    // um vetor plausível e errado — o modo de falha pior, porque produz um
    // ranking que ninguém desconfia.
    final preco = umPeso('preco');
    final distancia = umPeso('distancia');
    final completude = umPeso('completude');

    final soma = preco + distancia + completude;
    if ((soma - 1).abs() > folgaDaSoma) {
      throw FormatException('os pesos somam $soma, não 1');
    }

    return Pesos(preco: preco, distancia: distancia, completude: completude);
  }
}
