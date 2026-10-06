import 'package:geolocator/geolocator.dart';

import '../../core/erros.dart';
import '../../core/resultado.dart';
import '../../dominio/entidades/localizacao.dart';
import '../../dominio/repositorios/servico_de_localizacao.dart';

/// Unico lugar do app que importa `package:geolocator`.
///
/// O que este objeto NAO faz e tao importante quanto o que ele faz: ele nao
/// guarda a ultima posicao, nao escreve em disco e nao registra a coordenada
/// em log. Cada chamada pergunta ao aparelho de novo. E o ADR-008 escrito em
/// codigo — nao existe cache para vazar.
class ServicoDeLocalizacaoGeolocator implements ServicoDeLocalizacao {
  const ServicoDeLocalizacaoGeolocator();

  @override
  Future<Resultado<Coordenada>> posicaoAtual() async {
    if (!await Geolocator.isLocationServiceEnabled()) {
      return const Falha(LocalizacaoIndisponivel());
    }

    final permissao = await _garantirPermissao();
    if (permissao != null) return Falha(permissao);

    // Assinatura da geolocator 12. A 13 troca estes dois parametros por um
    // objeto `locationSettings` — se a dependencia subir de versao, e aqui
    // que a mudanca acontece, e em nenhum outro arquivo do app.
    final posicao = await Geolocator.getCurrentPosition(
      // Media basta: a distancia entra no ranking em quilometros, e a
      // precisao alta custa bateria e tempo sem mudar o resultado.
      desiredAccuracy: LocationAccuracy.medium,
      timeLimit: const Duration(seconds: 15),
    );
    return Sucesso(
      Coordenada(latitude: posicao.latitude, longitude: posicao.longitude),
    );
  }

  /// Devolve o erro quando nao ha permissao, ou null quando ha.
  Future<ErroDeAplicacao?> _garantirPermissao() async {
    var permissao = await Geolocator.checkPermission();
    if (permissao == LocationPermission.denied) {
      permissao = await Geolocator.requestPermission();
    }
    return switch (permissao) {
      LocationPermission.denied => const LocalizacaoNegada(),
      LocationPermission.deniedForever =>
        const LocalizacaoNegada(definitiva: true),
      _ => null,
    };
  }
}
