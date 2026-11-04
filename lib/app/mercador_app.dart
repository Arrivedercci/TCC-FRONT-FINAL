import 'dart:async';

import 'package:flutter/material.dart';

import '../apresentacao/estado/controlador_da_lista.dart';
import '../apresentacao/estado/controlador_de_prioridades_em_uso.dart';
import '../apresentacao/estado/controlador_de_recomendacao.dart';
import '../apresentacao/tema/tema_mercador.dart';
import 'dependencias.dart';
import 'escopo_do_app.dart';
import 'rotas.dart';

class MercadorApp extends StatefulWidget {
  const MercadorApp({required this.dependencias, super.key});

  final Dependencias dependencias;

  @override
  State<MercadorApp> createState() => _MercadorAppState();
}

class _MercadorAppState extends State<MercadorApp> {
  late final ControladorDaLista _lista = ControladorDaLista(
    deposito: widget.dependencias.depositoDaLista,
  );
  late final ControladorDePrioridadesEmUso _prioridades =
      ControladorDePrioridadesEmUso(
    deposito: widget.dependencias.depositoDePrioridades,
  );
  late final ControladorDeRecomendacao _recomendacao =
      ControladorDeRecomendacao(
    recomendarMercados: widget.dependencias.recomendarMercados,
    obterLocalizacao: widget.dependencias.obterLocalizacao,
    listarOrigens: widget.dependencias.listarOrigens,
    // A unica ligacao entre os dois controladores, e num sentido so: o de
    // recomendacao pergunta qual vetor usar e nao guarda copia. O grafo e
    // montado aqui porque e aqui que os dois nascem.
    pesosEmUso: () => _prioridades.pesosEmUso,
  );

  @override
  void initState() {
    super.initState();
    // Aqui e nao em didChangeDependencies: as dependencias vem do proprio
    // widget, nao da arvore, entao nao ha motivo para esperar.
    unawaited(_lista.restaurar());
    unawaited(_prioridades.restaurar());
  }

  @override
  void dispose() {
    _lista.dispose();
    _prioridades.dispose();
    _recomendacao.dispose();
    widget.dependencias.encerrar();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return EscopoDoApp(
      dependencias: widget.dependencias,
      lista: _lista,
      recomendacao: _recomendacao,
      prioridades: _prioridades,
      child: MaterialApp(
        title: 'Mercador',
        debugShowCheckedModeBanner: false,
        theme: TemaMercador.construir(),
        home: Rotas.telaInicial(),
      ),
    );
  }
}
