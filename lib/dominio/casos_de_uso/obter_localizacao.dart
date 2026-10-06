import '../../core/resultado.dart';
import '../entidades/localizacao.dart';
import '../repositorios/servico_de_localizacao.dart';

/// Um caso de uso de uma linha so parece desnecessario, mas ele e o ponto
/// onde a tela para de conhecer o servico: amanha, quando entrar a conversao
/// de CEP em coordenada, a mudanca acontece aqui e nenhuma tela muda.
class ObterLocalizacao {
  const ObterLocalizacao(this._servico);

  final ServicoDeLocalizacao _servico;

  Future<Resultado<Coordenada>> call() => _servico.posicaoAtual();
}
