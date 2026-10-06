/// Um ponto no mapa.
///
/// Esta classe nao tem serializacao para disco de proposito. A localizacao do
/// usuario nao e persistida em lugar nenhum (ADR-008): ela existe em memoria
/// durante a consulta e morre com ela.
class Coordenada {
  const Coordenada({required this.latitude, required this.longitude});

  final double latitude;
  final double longitude;

  @override
  String toString() => 'Coordenada(...)';
}
