import '../../dominio/entidades/localizacao.dart';
import '../../dominio/entidades/origem_sugerida.dart';

/// Traducao entre o JSON de /api/origens e a entidade.
abstract final class OrigemDto {
  static OrigemSugerida doJson(Map<String, Object?> json) {
    final bairro = json['bairro'];
    if (bairro is! String || bairro.trim().isEmpty) {
      throw const FormatException('bairro ausente');
    }

    final latitude = json['latitude'];
    final longitude = json['longitude'];
    if (latitude is! num || longitude is! num) {
      throw const FormatException('coordenada ausente ou nao numerica');
    }

    return OrigemSugerida(
      bairro: bairro.trim(),
      coordenada: Coordenada(
        latitude: latitude.toDouble(),
        longitude: longitude.toDouble(),
      ),
      // Ausente vale zero, nao erro: a contagem e informativa, e uma origem
      // sem ela ainda serve para calcular distancia.
      mercados: (json['mercados'] as num?)?.toInt() ?? 0,
    );
  }
}
