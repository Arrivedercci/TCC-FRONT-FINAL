/// Erros que atravessam as fronteiras entre camadas.
///
/// Nenhuma excecao de biblioteca (SocketException, FormatException, uma
/// PlatformException do geolocator) escapa da camada de dados. Ela e
/// traduzida para um destes tipos antes de subir. A apresentacao nunca
/// precisa saber que existe HTTP, e o dominio tambem nao.
sealed class ErroDeAplicacao {
  const ErroDeAplicacao();

  /// Texto que pode ser mostrado ao usuario como esta.
  String get mensagem;
}

/// Nao foi possivel falar com o servidor: rede fora, servidor desligado,
/// CORS recusado.
final class SemConexao extends ErroDeAplicacao {
  const SemConexao();

  @override
  String get mensagem =>
      'Nao consegui falar com o servidor. Verifique se a API esta no ar.';
}

/// O servidor respondeu, mas com erro. Guarda o status para diagnostico e o
/// detalhe do ProblemDetail quando ele veio.
final class ErroDoServidor extends ErroDeAplicacao {
  const ErroDoServidor(this.status, [this.detalhe]);

  final int status;
  final String? detalhe;

  @override
  String get mensagem => detalhe ?? 'O servidor respondeu com erro $status.';
}

/// O servidor respondeu 2xx, mas o corpo nao tem o formato combinado.
/// Quase sempre significa contrato divergente entre app e API.
final class RespostaInesperada extends ErroDeAplicacao {
  const RespostaInesperada(this.motivo);

  final String motivo;

  @override
  String get mensagem => 'A resposta do servidor nao foi entendida.';
}

/// Entrada recusada por uma regra do dominio, antes de qualquer rede.
final class EntradaInvalida extends ErroDeAplicacao {
  const EntradaInvalida(this.mensagem);

  @override
  final String mensagem;
}

/// O usuario negou o acesso a localizacao.
final class LocalizacaoNegada extends ErroDeAplicacao {
  const LocalizacaoNegada({this.definitiva = false});

  /// true quando a negativa e permanente e so as configuracoes do sistema
  /// podem reverter: pedir de novo nao adianta, e a tela precisa dizer isso.
  final bool definitiva;

  @override
  String get mensagem => definitiva
      ? 'O acesso a localizacao esta bloqueado nas configuracoes do aparelho.'
      : 'Sem a localizacao nao da para medir distancia. Informe um CEP.';
}

/// O servico de localizacao do aparelho esta desligado.
final class LocalizacaoIndisponivel extends ErroDeAplicacao {
  const LocalizacaoIndisponivel();

  @override
  String get mensagem => 'A localizacao do aparelho esta desligada.';
}

/// O armazenamento do próprio aparelho não respondeu: aba anônima, dados do
/// site bloqueados, cota cheia.
///
/// Não é erro de rede e não impede o app de funcionar — impede apenas que uma
/// escolha do usuário sobreviva ao fechamento. A mensagem diz isso, porque
/// "falhou" sem dizer o que se perdeu levaria a pessoa a tentar de novo sem
/// motivo.
final class ArmazenamentoIndisponivel extends ErroDeAplicacao {
  const ArmazenamentoIndisponivel();

  @override
  String get mensagem =>
      'Não consegui guardar nada neste aparelho. Sua escolha vale para esta '
      'sessão, mas não ficará salva.';
}
