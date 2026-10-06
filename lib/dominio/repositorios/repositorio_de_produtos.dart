import '../../core/resultado.dart';
import '../entidades/produto.dart';

/// Contrato do catalogo, declarado pelo dominio e implementado fora dele.
/// Inversao de dependencia: quem define a interface e quem a usa, nao quem a
/// implementa. Trocar HTTP por cache local nao toca em nada aqui.
abstract interface class RepositorioDeProdutos {
  Future<Resultado<List<Produto>>> buscarPorTermo(String termo);
}
