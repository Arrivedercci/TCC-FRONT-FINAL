import 'package:flutter/foundation.dart';

import '../../core/resultado.dart';
import '../../dominio/entidades/comparacoes_bwm.dart';
import '../../dominio/entidades/pesos_elicitados.dart';
import '../../dominio/entidades/prioridades.dart';
import '../../dominio/entidades/recomendacao.dart' show Pesos;
import '../../dominio/repositorios/deposito_de_prioridades.dart';
import 'estado_de_carga.dart';

/// Dono das prioridades em uso. Vive o app inteiro.
///
/// NÃO confundir com `ControladorDePrioridades`, que é o estado do formulário
/// BWM e morre com a tela de prioridades. Este responde a uma pergunta só, e
/// ela vale em qualquer tela: o ranking está usando os pesos do servidor ou os
/// que o usuário elicitou neste aparelho?
///
/// Ele é o único dono dessa resposta. `ControladorDeRecomendacao` não guarda
/// mais vetor nenhum: ele recebe uma função que pergunta a este controlador
/// qual vetor enviar, na hora de consultar. Dois donos do mesmo dado
/// divergiriam na primeira tela que esquecesse de atualizar um deles.
class ControladorDePrioridadesEmUso extends ChangeNotifier {
  ControladorDePrioridadesEmUso({
    required DepositoDePrioridades deposito,
    DateTime Function()? agora,
  })  : _deposito = deposito,
        _agora = agora ?? DateTime.now;

  final DepositoDePrioridades _deposito;

  /// De onde sai a data da elicitação. Injetável para que o teste não dependa
  /// do relógio da máquina que roda a suíte.
  final DateTime Function() _agora;

  /// Começa carregando, não ociosa: a leitura é disparada na abertura do app, e
  /// um estado "ociosa" faria a tela inicial mostrar "prioridades padrão" por um
  /// instante antes de trocar para "suas prioridades" — um pisca-pisca por
  /// milissegundos de leitura de disco.
  EstadoDeCarga<Prioridades> _estado = const Carregando();

  bool _guardadas = true;

  EstadoDeCarga<Prioridades> get estado => _estado;

  /// O que vale agora.
  ///
  /// Enquanto carrega — e quando o armazenamento recusou responder — o que vale
  /// é o padrão, porque é o que a requisição vai de fato usar. Dizer outra
  /// coisa na tela seria descrever um estado que não existe.
  Prioridades get emUso => switch (_estado) {
        Pronto<Prioridades>(:final dados) => dados,
        _ => const PrioridadesPadrao(),
      };

  bool get personalizadas => emUso is PrioridadesPersonalizadas;

  /// O vetor a enviar no pedido de recomendação. Nulo faz o servidor usar a
  /// elicitação de referência do autor.
  Pesos? get pesosEmUso => emUso.pesos;

  /// As respostas da última elicitação, para reabrir o formulário já
  /// preenchido. Nulo no padrão.
  ComparacoesBwm? get respostasAnteriores => switch (emUso) {
        PrioridadesPersonalizadas(:final respostas) => respostas,
        PrioridadesPadrao() => null,
      };

  /// Se o que está em uso também está gravado no aparelho.
  ///
  /// Falso quando o armazenamento recusou: as prioridades valem para esta
  /// sessão e vão embora no fechamento. A tela precisa saber para não prometer
  /// o que não aconteceu.
  bool get guardadas => _guardadas;

  /// Lê o que ficou da última vez. Chamado uma vez, na abertura.
  Future<void> restaurar() async {
    final resultado = await _deposito.carregar();
    _estado = switch (resultado) {
      Sucesso(:final valor) => Pronto(valor),
      Falha(:final erro) => ComErro(erro),
    };
    _guardadas = resultado is Sucesso<Prioridades>;
    notifyListeners();
  }

  /// Adota o que o usuário acabou de elicitar e grava.
  ///
  /// As prioridades passam a valer em memória mesmo quando a gravação falha, e
  /// o erro é devolvido em vez de engolido. A alternativa — adotar só se
  /// gravou — tiraria o recurso de quem navega em aba anônima, onde o
  /// armazenamento é recusado por projeto. Quem chama avisa que não ficou
  /// salvo, e `guardadas` fica falso para que a tela inicial não diga que
  /// ficou.
  ///
  /// As RESPOSTAS entram junto com o vetor, nunca o vetor sozinho: é o que
  /// mantém a procedência do que o app envia ao servidor.
  Future<Resultado<Prioridades>> adotar({
    required ComparacoesBwm respostas,
    required PesosElicitados elicitados,
  }) async {
    final prioridades = PrioridadesPersonalizadas(
      respostas: respostas,
      elicitados: elicitados,
      elicitadasEm: _agora(),
    );

    final resultado = await _deposito.salvar(prioridades);
    _estado = Pronto(prioridades);
    _guardadas = resultado is Sucesso<Prioridades>;
    notifyListeners();
    return resultado;
  }

  /// Apaga as prioridades do aparelho e volta ao vetor do servidor.
  Future<Resultado<Prioridades>> voltarAoPadrao() async {
    final resultado = await _deposito.limpar();

    // Ao contrário de `adotar`, aqui o estado em memória só muda se o registro
    // saiu do aparelho. Mostrar "padrão" na tela com o registro ainda gravado
    // faria as prioridades antigas ressurgirem na próxima abertura, e a pessoa
    // veria a escolha dela ser desfeita sem ter pedido.
    if (resultado case Sucesso()) {
      _estado = const Pronto(PrioridadesPadrao());
      _guardadas = true;
      notifyListeners();
    }

    return resultado;
  }
}
