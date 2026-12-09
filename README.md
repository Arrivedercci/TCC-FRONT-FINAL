# Mercador — aplicativo

Cliente Flutter do Mercador, um sistema de apoio à decisão que recomenda
mercados em Salvador a partir de uma lista de compras, com preços de notas
fiscais eletrônicas publicados pelo Preço da Hora Bahia. Faz parte do Trabalho
de Conclusão de Curso de Yuri Moreira Cardoso Silva Vasconcelos (Instituto de
Computação, UFBA).

- Aplicativo publicado: https://mercador-front.app.ic.ufba.br
- Servidor (API, base de preços e experimentos): https://github.com/Arrivedercci/TCC-FINAL

## O que o aplicativo faz

1. **Lista de compras.** A busca devolve *classes de produto*, que reúnem
   marcas equivalentes de um mesmo produto (por exemplo, "café torrado e moído
   250 g"), e *produtos avulsos*, sem troca de marca. Numa classe, o servidor
   considera em cada mercado a marca aceita mais barata. A folha de marcas
   permite restringir as marcas aceitas e não deixa desmarcar a última.
2. **Origem.** Pelo GPS do aparelho ou pela escolha de um bairro. A origem de
   um bairro é a mediana das coordenadas dos mercados daquele bairro na base.
3. **Ranking.** Cada mercado aparece com a nota de 0 a 100, o custo da cesta,
   a distância em linha reta, os itens disponíveis e barras que mostram quanto
   cada critério (preço, distância e completude) tirou da nota. O detalhe de um
   mercado mostra a conta item a item: a marca considerada, o preço vezes a
   quantidade, os itens com preço estimado e os itens sem preço na base.
4. **Prioridades (opcional).** Cinco perguntas do *Best-Worst Method* (BWM),
   com rótulos verbais. O servidor calcula os pesos e o índice de
   inconsistência ξ, que o app sempre exibe. Se o critério declarado mais
   importante não receber o maior peso, o app sugere rever as respostas.

## Como rodar

    flutter pub get
    flutter run -d chrome --dart-define=MERCADOR_API=http://localhost:8080
    flutter run -d android --dart-define=MERCADOR_API=http://10.0.2.2:8080

O endereço da API é injetado em tempo de compilação por `--dart-define`.
Sem ele, o padrão é `http://localhost:8080`, que serve para o Chrome mas não
para o emulador Android (ali o host é 10.0.2.2).

O backend precisa aceitar a origem do app: veja
`mercador.api.origens-permitidas` no `application.yml` do servidor.

## Testes

    flutter test

São 162 testes, incluindo um que monta o aplicativo inteiro com todos os
acessos externos substituídos por dublês, o que verifica a separação entre as
camadas.

## Publicação

O `Dockerfile` compila o app para web (Flutter 3.22.2, versão fixa) e serve os
arquivos estáticos com nginx. O endereço da API entra no build pelo
`ARG MERCADOR_API`, hoje `https://mercador.app.ic.ufba.br`: trocar exige
novo build. Página e API precisam usar o mesmo esquema (HTTPS nos dois), senão
o navegador bloqueia as chamadas como conteúdo misto. O app é instalável como
PWA.

## Organização

    lib/
      dominio/        regras e contratos. Dart puro: não importa Flutter,
                      nem http, nem geolocator.
      dados/          implementações dos contratos do domínio (HTTP, GPS,
                      persistência local).
      apresentacao/   tema, estado, telas e widgets.
      app/            composição (quem instancia quem) e rotas.
      core/           tipos compartilhados: Resultado, erros, cliente HTTP.

A seta de dependência aponta sempre para dentro: `apresentacao` e `dados`
conhecem `dominio`; `dominio` não conhece ninguém. Trocar HTTP por outro
transporte, ou geolocator por outro plugin, não toca em nenhuma regra.

## Decisões

- **Os pesos sempre vêm de uma elicitação.** Sem prioridades respondidas, o
  app não envia pesos e o servidor usa o vetor padrão. Com elas, o app envia o
  vetor que `/api/pesos/bwm` devolveu, nunca um vetor montado à mão. A tela
  inicial indica se estão em uso os pesos do usuário ou os pesos padrão, e a
  resposta da recomendação traz os pesos que o servidor de fato usou.
- **O que fica no aparelho.** A lista de compras, as marcas aceitas em cada
  item e as prioridades (as respostas, o vetor, o ξ e a data) ficam em
  `shared_preferences` (`localStorage` na web). Nada disso é enviado ao
  servidor para ser guardado. O que é lido do disco é validado antes do uso.
- **A localização nunca é gravada** (ADR-008). Ela vive num campo privado do
  controlador, vai na requisição e some quando o controlador é descartado.
  Não há chave de coordenada no `shared_preferences`, nem arquivo, nem log.
- **O cliente não faz aritmética de dinheiro.** Os totais chegam prontos do
  servidor, que usa `BigDecimal`. Aqui o valor só é formatado.

## Android nativo

O uso previsto é pelo navegador. Para gerar o app Android nativo, inclua em
`android/app/src/main/AndroidManifest.xml`, acima de `<application>`:

    <uses-permission android:name="android.permission.ACCESS_COARSE_LOCATION"/>
    <uses-permission android:name="android.permission.ACCESS_FINE_LOCATION"/>

E, **só para desenvolvimento**, no `<application>`:

    android:usesCleartextTraffic="true"

Sem isso o Android bloqueia HTTP em claro e a chamada a 10.0.2.2 falha sem
mensagem clara.

## Limitações

- **Base de preços.** Os preços vêm de um levantamento de 10/11/2026 num raio
  de 3 km, com nove classes de produtos da cesta básica. Outros produtos não
  aparecem na busca, e origens longe dessa área encontram poucos mercados.
- **Endereço ou CEP como origem.** Converter endereço em coordenada exige um
  serviço de geocodificação externo; por isso a origem é o GPS ou um bairro.
- **Rota por rua.** A distância é em linha reta (ADR-009).
- **iOS nativo.** Não foi compilado; no iPhone, o app funciona pelo navegador.
