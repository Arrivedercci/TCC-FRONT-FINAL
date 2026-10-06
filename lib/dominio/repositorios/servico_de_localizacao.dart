import '../../core/resultado.dart';
import '../entidades/localizacao.dart';

/// O dominio pede "onde estou" sem saber que existe GPS, permissao de
/// sistema ou plugin. Quem responde e a camada de dados.
///
/// A interface nao tem `salvar` nem `ultimaPosicao`: nao existe metodo para
/// guardar a localizacao porque guardar nao e permitido (ADR-008). A regra
/// esta na forma do contrato, nao so num comentario.
abstract interface class ServicoDeLocalizacao {
  Future<Resultado<Coordenada>> posicaoAtual();
}
