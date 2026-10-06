/// Contrato minimo de transporte, declarado longe de qualquer biblioteca.
///
/// Os repositorios dependem desta interface, nao de `package:http`. Trocar a
/// biblioteca, ou passar um duble em teste, nao mexe em nenhum repositorio.
/// A interface tem so os dois verbos que a API usa: mais do que isso seria
/// obrigar implementacoes a preencher metodos que ninguem chama.
abstract interface class ClienteHttp {
  Future<RespostaHttp> obter(
    String caminho, {
    Map<String, String>? parametros,
  });

  Future<RespostaHttp> publicar(String caminho, {required Object corpo});
}

/// Resposta crua. A traducao para entidades acontece nos DTOs.
class RespostaHttp {
  const RespostaHttp({required this.status, required this.corpo});

  final int status;
  final String corpo;

  bool get deuCerto => status >= 200 && status < 300;
}
