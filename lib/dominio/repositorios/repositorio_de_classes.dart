import '../../core/resultado.dart';
import '../entidades/classe_de_produto.dart';

/// Contrato do catalogo de classes (ADR-013 5), declarado pelo dominio.
///
/// Separado de `RepositorioDeProdutos` porque as formas diferem e os endpoints
/// tambem: `/api/classes` devolve classe com membros, `/api/produtos` devolve
/// produto. Juntar os dois num contrato so obrigaria um discriminador e nao
/// serviria nenhum dos dois chamadores.
abstract interface class RepositorioDeClasses {
  Future<Resultado<List<ClasseDeProduto>>> buscarPorTermo(String termo);
}
