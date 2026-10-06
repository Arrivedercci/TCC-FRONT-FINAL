/// Endereco da API, decidido em tempo de compilacao.
///
/// Nao ha URL fixa no meio do codigo: `flutter run --dart-define=MERCADOR_API=...`
/// troca o alvo sem editar arquivo nenhum. O padrao serve ao Chrome; no
/// emulador Android o host da maquina e 10.0.2.2, nao localhost.
class ConfiguracaoDaApi {
  const ConfiguracaoDaApi({
    this.base = const String.fromEnvironment(
      'MERCADOR_API',
      defaultValue: 'http://localhost:8080',
    ),
    this.tempoLimite = const Duration(seconds: 12),
  });

  final String base;
  final Duration tempoLimite;

  Uri caminho(String rota, [Map<String, String> parametros = const {}]) {
    final uri = Uri.parse('$base$rota');
    return parametros.isEmpty ? uri : uri.replace(queryParameters: parametros);
  }
}
